import 'dart:io';

import 'package:envelo/src/settings/app_settings.dart';
import 'package:envelo/src/updates/automatic_checks.dart';
import 'package:envelo/src/updates/update_check_throttle.dart';
import 'package:envelo/src/updates/update_controller.dart';
import 'package:envelo/src/updates/update_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  late Directory directory;
  late SharedPreferences prefs;
  late FakeUpdatePlatform platform;
  late List<Uri> requests;
  var now = DateTime(2026, 12, 7, 9);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('envelo_updates_');
    // Automatic checks on (spec 0020); their own tests turn them off.
    SharedPreferences.setMockInitialValues({
      AutomaticUpdateChecksController.key: true,
    });
    prefs = await SharedPreferences.getInstance();
    platform = FakeUpdatePlatform(directory: directory);
    requests = [];
    now = DateTime(2026, 12, 7, 9);
  });

  tearDown(() => directory.delete(recursive: true));

  ProviderContainer container({
    http.Client? client,
    String installed = '0.2.0',
    bool enabled = true,
  }) {
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        updaterEnabledProvider.overrideWithValue(enabled),
        currentVersionProvider.overrideWithValue(installed),
        updatePlatformProvider.overrideWithValue(platform),
        updateClockProvider.overrideWithValue(() => now),
        updateServiceProvider.overrideWithValue(
          UpdateService(
            client ?? fakeGithub(releaseJson('0.3.0'), requests: requests),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  UpdateController controllerOf(ProviderContainer c) =>
      c.read(updateControllerProvider.notifier);

  test('finds a newer release and its APK for this device', () async {
    final c = container();
    final update = await controllerOf(c).check();
    expect(update?.version.toString(), '0.3.0');
    expect(update?.apk.name, 'envelo-0.3.0-arm64-v8a.apk');
    expect(update?.sha256, apkSha256);
    expect(c.read(updateControllerProvider), isA<UpdateAvailable>());
  });

  test('is up to date with the same or a newer version', () async {
    for (final installed in ['0.3.0', '0.10.0']) {
      final c = container(installed: installed);
      expect(await controllerOf(c).check(), isNull);
      expect(c.read(updateControllerProvider), isA<UpdateUpToDate>());
    }
  });

  test('does nothing when disabled', () async {
    final c = container(enabled: false);
    expect(await controllerOf(c).check(), isNull);
    expect(await controllerOf(c).checkOnStartup(), isNull);
    expect(requests, isEmpty);
    expect(c.read(updateControllerProvider), isA<UpdateIdle>());
  });

  test('checks at startup at most once a day', () async {
    expect(await controllerOf(container()).checkOnStartup(), isNotNull);
    expect(requests, isNotEmpty);

    // Next start, a few hours later.
    requests.clear();
    now = now.add(const Duration(hours: 5));
    expect(await controllerOf(container()).checkOnStartup(), isNull);
    expect(requests, isEmpty);

    // The day after.
    now = now.add(const Duration(days: 1));
    expect(await controllerOf(container()).checkOnStartup(), isNotNull);
  });

  group('automatic checks (spec 0020)', () {
    test('R1: off, no check at startup; Check still checks', () async {
      await prefs.setBool(AutomaticUpdateChecksController.key, false);
      final c = container();
      expect(await controllerOf(c).checkOnStartup(), isNull);
      expect(requests, isEmpty);
      expect(c.read(updateControllerProvider), isA<UpdateIdle>());

      expect(await controllerOf(c).check(), isNotNull);
      expect(requests, isNotEmpty);
      expect(c.read(automaticUpdateChecksProvider).on, isFalse);
    });

    test('R1: never answered on a new install reads as off', () async {
      await prefs.clear();
      final c = container();
      final automatic = c.read(automaticUpdateChecksProvider);
      expect(automatic.on, isFalse);
      expect(automatic.answered, isFalse);
      expect(await controllerOf(c).checkOnStartup(), isNull);
      expect(requests, isEmpty);
    });

    test('R7: never answered, but checked under an earlier version, reads '
        'as on', () async {
      await prefs.clear();
      await prefs.setInt(
        UpdateCheckThrottle.lastCheckKey,
        now.subtract(const Duration(days: 2)).millisecondsSinceEpoch,
      );
      final c = container();
      final automatic = c.read(automaticUpdateChecksProvider);
      expect(automatic.on, isTrue);
      expect(automatic.answered, isFalse);
      expect(await controllerOf(c).checkOnStartup(), isNotNull);
      // Nothing is stored for them: the answer stays "not given".
      expect(prefs.containsKey(AutomaticUpdateChecksController.key), isFalse);
    });

    test('an answer wins over an earlier check', () async {
      await prefs.setBool(AutomaticUpdateChecksController.key, false);
      await prefs.setInt(
        UpdateCheckThrottle.lastCheckKey,
        now.subtract(const Duration(days: 2)).millisecondsSinceEpoch,
      );
      final c = container();
      expect(c.read(automaticUpdateChecksProvider).on, isFalse);
      expect(await controllerOf(c).checkOnStartup(), isNull);
      expect(requests, isEmpty);
    });
  });

  test('shows network failures and retries at the next start', () async {
    final c = container(
      client: MockClient(
        (_) => Future.error(const SocketException('No route to host')),
      ),
    );
    expect(await controllerOf(c).checkOnStartup(), isNull);
    final state = c.read(updateControllerProvider);
    expect(state, isA<UpdateFailed>());
    expect((state as UpdateFailed).error.kind, UpdateErrorKind.network);
    expect(prefs.getInt(UpdateCheckThrottle.lastCheckKey), isNull);
  });

  test('reports a release without an APK for this device', () async {
    final c = container(
      client: fakeGithub(releaseJson('0.3.0', abis: ['armeabi-v7a'])),
    );
    await controllerOf(c).check();
    final state = c.read(updateControllerProvider) as UpdateFailed;
    expect(state.error.kind, UpdateErrorKind.invalidRelease);
  });

  test('downloads, verifies and opens the installer', () async {
    final c = container();
    await controllerOf(c).check();
    await controllerOf(c).downloadAndInstall();

    final state = c.read(updateControllerProvider) as UpdateReadyToInstall;
    expect(state.apk.readAsBytesSync(), apkBytes);
    expect(platform.installed, [state.apk.path]);
    expect(platform.openedSettings, 0);
  });

  test('asks for the install permission first, then installs', () async {
    platform.canInstall = false;
    final c = container();
    await controllerOf(c).check();
    await controllerOf(c).downloadAndInstall();

    var state = c.read(updateControllerProvider) as UpdateReadyToInstall;
    expect(state.needsPermission, isTrue);
    expect(platform.openedSettings, 1);
    expect(platform.installed, isEmpty);

    platform.canInstall = true;
    await controllerOf(c).install();
    state = c.read(updateControllerProvider) as UpdateReadyToInstall;
    expect(state.needsPermission, isFalse);
    expect(platform.installed, [state.apk.path]);
  });

  test('rejects a corrupted download and offers to retry it', () async {
    final c = container(
      client: fakeGithub(releaseJson('0.3.0'), sha: '0' * 64),
    );
    await controllerOf(c).check();
    await controllerOf(c).downloadAndInstall();

    final state = c.read(updateControllerProvider) as UpdateFailed;
    expect(state.error.kind, UpdateErrorKind.checksumMismatch);
    expect(state.update, isNotNull, reason: 'retry downloads again');
    expect(platform.installed, isEmpty);
    expect(directory.listSync(), isEmpty);
  });
}
