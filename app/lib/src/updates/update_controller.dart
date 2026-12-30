import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../settings/app_settings.dart';
import 'automatic_checks.dart';
import 'github_release.dart';
import 'release_version.dart';
import 'update_check_throttle.dart';
import 'update_platform.dart';
import 'update_service.dart';

/// In-app updater for the APKs published on GitHub Releases
/// (docs/adr/0006-distribution-and-updates.md).
///
/// Only the release workflow builds with `--dart-define=ENVELO_UPDATER=true`.
/// Store builds leave it off: there the updater is inert and hidden.
const _updaterBuildFlag = bool.fromEnvironment('ENVELO_UPDATER');

/// The installed version, from `--dart-define=ENVELO_VERSION=x.y.z`, as
/// About shows it; `dev` for a development build.
final currentVersionProvider = Provider<String>(
  (ref) => const String.fromEnvironment('ENVELO_VERSION', defaultValue: 'dev'),
);

/// The updater runs only in GitHub builds, on Android, with a real version
/// number (a `dev` build never updates).
final updaterEnabledProvider = Provider<bool>(
  (ref) =>
      _updaterBuildFlag &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      ReleaseVersion.tryParse(ref.watch(currentVersionProvider)) != null,
);

final updateHttpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final updateServiceProvider = Provider<UpdateService>(
  (ref) => UpdateService(ref.watch(updateHttpClientProvider)),
);

final updatePlatformProvider = Provider<UpdatePlatform>(
  (ref) => const AndroidUpdatePlatform(),
);

final updateClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

final updateControllerProvider =
    NotifierProvider<UpdateController, UpdateState>(UpdateController.new);

/// A newer release, with the APK chosen for this device.
@immutable
class AvailableUpdate {
  const AvailableUpdate({
    required this.release,
    required this.apk,
    required this.sha256,
    this.newReleases = const [],
  });

  /// The latest release, the one to install.
  final GithubRelease release;

  /// Every release after the installed version, newest first, at most
  /// [maxNotes]: their notes are shown under "What's new" (spec 0007, R12).
  /// Starts with [release].
  final List<GithubRelease> newReleases;

  static const maxNotes = 10;
  final ReleaseAsset apk;

  /// Expected digest of [apk], from the release's `SHA256SUMS`.
  final String sha256;

  ReleaseVersion get version => release.version;
}

sealed class UpdateState {
  const UpdateState();
}

/// Not checked yet since the app started.
final class UpdateIdle extends UpdateState {
  const UpdateIdle();
}

final class UpdateChecking extends UpdateState {
  const UpdateChecking();
}

final class UpdateUpToDate extends UpdateState {
  const UpdateUpToDate();
}

final class UpdateAvailable extends UpdateState {
  const UpdateAvailable(this.update);

  final AvailableUpdate update;
}

final class UpdateDownloading extends UpdateState {
  const UpdateDownloading(this.update, {this.progress});

  final AvailableUpdate update;

  /// From 0 to 1, `null` while the size is unknown.
  final double? progress;
}

/// Downloaded and verified, handed (or about to be) to the installer.
final class UpdateReadyToInstall extends UpdateState {
  const UpdateReadyToInstall(
    this.update,
    this.apk, {
    this.needsPermission = false,
  });

  final AvailableUpdate update;
  final File apk;

  /// The user was sent to the system screen that allows Envelo to install
  /// apps, and must come back and try again.
  final bool needsPermission;
}

final class UpdateFailed extends UpdateState {
  const UpdateFailed(this.error, {this.update, this.apk});

  final UpdateException error;

  /// Set when the check succeeded and a later step failed.
  final AvailableUpdate? update;

  /// Set when only the installation failed.
  final File? apk;
}

class UpdateController extends Notifier<UpdateState> {
  @override
  UpdateState build() => const UpdateIdle();

  UpdateService get _service => ref.read(updateServiceProvider);
  UpdatePlatform get _platform => ref.read(updatePlatformProvider);
  UpdateCheckThrottle get _throttle => UpdateCheckThrottle(
    ref.read(sharedPreferencesProvider),
    now: ref.read(updateClockProvider),
  );

  /// Checks at most once a day, when the app starts, and only when
  /// automatic checks are on (spec 0020, R1 and R2). Returns the update
  /// found, if any, so the caller can tell the user.
  Future<AvailableUpdate?> checkOnStartup() async {
    if (!ref.read(updaterEnabledProvider) ||
        !ref.read(automaticUpdateChecksProvider).on ||
        state is! UpdateIdle ||
        !_throttle.isDue) {
      return null;
    }
    return check();
  }

  /// Looks for a newer release on GitHub.
  Future<AvailableUpdate?> check() async {
    final current = ReleaseVersion.tryParse(ref.read(currentVersionProvider));
    if (!ref.read(updaterEnabledProvider) ||
        current == null ||
        state is UpdateChecking ||
        state is UpdateDownloading) {
      return null;
    }
    state = const UpdateChecking();
    try {
      final releases = await _service.fetchReleases();
      final newer = [
        for (final release in releases)
          if (release.version > current) release,
      ];
      final update = newer.isEmpty ? null : await _prepare(newer);
      await _throttle.markChecked();
      if (!ref.mounted) return null;
      state = update == null ? const UpdateUpToDate() : UpdateAvailable(update);
      if (update == null) await _clearDownloads();
      return update;
    } on Object catch (e) {
      _fail(e);
      return null;
    }
  }

  /// Downloads the available update, checks it and opens the installer.
  Future<void> downloadAndInstall() async {
    final update = switch (state) {
      UpdateAvailable(:final update) => update,
      UpdateFailed(:final update?) => update,
      _ => null,
    };
    if (update == null) return;
    state = UpdateDownloading(update);
    try {
      final directory = await _platform.updatesDirectory();
      var shownPercent = -1;
      final apk = await _service.download(
        update.apk,
        expectedSha256: update.sha256,
        directory: directory,
        onProgress: (received, total) {
          if (total == null || total <= 0 || !ref.mounted) return;
          // One rebuild per percent is plenty.
          final percent = received * 100 ~/ total;
          if (percent == shownPercent) return;
          shownPercent = percent;
          state = UpdateDownloading(update, progress: received / total);
        },
      );
      if (!ref.mounted) return;
      state = UpdateReadyToInstall(update, apk);
    } on Object catch (e) {
      _fail(e, update: update);
      return;
    }
    await install();
  }

  /// Hands the downloaded update to the Android installer. The first time,
  /// sends the user to the screen that allows Envelo to install apps.
  Future<void> install() async {
    final ready = switch (state) {
      final UpdateReadyToInstall ready => ready,
      UpdateFailed(:final update?, :final apk?) => UpdateReadyToInstall(
        update,
        apk,
      ),
      _ => null,
    };
    if (ready == null) return;
    try {
      if (!await _platform.canInstallPackages()) {
        state = UpdateReadyToInstall(
          ready.update,
          ready.apk,
          needsPermission: true,
        );
        await _platform.openInstallSettings();
        return;
      }
      state = UpdateReadyToInstall(ready.update, ready.apk);
      await _platform.installApk(ready.apk);
    } on Object catch (e) {
      _fail(
        UpdateException(UpdateErrorKind.install, cause: e),
        update: ready.update,
        apk: ready.apk,
      );
    }
  }

  /// Retries the step that failed.
  Future<void> retry() async {
    switch (state) {
      case UpdateFailed(apk: _?):
        await install();
      case UpdateFailed(update: _?):
        await downloadAndInstall();
      default:
        await check();
    }
  }

  Future<AvailableUpdate> _prepare(List<GithubRelease> newer) async {
    final release = newer.first;
    final apk = release.apkFor(await _platform.primaryAbi());
    if (apk == null) {
      throw const UpdateException(
        UpdateErrorKind.invalidRelease,
        cause: 'No APK for this device',
      );
    }
    final sha256 = (await _service.fetchChecksums(release))[apk.name];
    if (sha256 == null) {
      throw UpdateException(
        UpdateErrorKind.invalidRelease,
        cause: 'No checksum for ${apk.name}',
      );
    }
    return AvailableUpdate(
      release: release,
      apk: apk,
      sha256: sha256,
      newReleases: newer.take(AvailableUpdate.maxNotes).toList(),
    );
  }

  /// Removes the APK of an update that is now installed. Best effort: the
  /// next download clears it anyway.
  Future<void> _clearDownloads() async {
    try {
      await _service.clearDownloads(await _platform.updatesDirectory());
    } on Object catch (e) {
      debugPrint('Envelo updater: could not clear old downloads: $e');
    }
  }

  void _fail(Object error, {AvailableUpdate? update, File? apk}) {
    final exception = error is UpdateException
        ? error
        : UpdateException(UpdateErrorKind.unknown, cause: error);
    debugPrint('Envelo updater: $exception');
    if (ref.mounted) {
      state = UpdateFailed(exception, update: update, apk: apk);
    }
  }
}
