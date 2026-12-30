import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../notifications/notification_scheduler.dart';
import '../../notifications/notification_settings.dart';
import '../../settings/app_settings.dart';
import '../../updates/automatic_checks.dart';
import '../../updates/update_controller.dart';
import '../home/finish_setup.dart';
import '../import/bank_import.dart';
import '../intro/intro_screen.dart';
import '../reports/reports_screen.dart';

final resetEverythingProvider = Provider<ResetEverything>(ResetEverything.new);

/// Reset everything (spec 0014, R8 to R11): erases the budget, the device
/// preferences and the notifications on this phone, so that Envelo starts
/// again as on its first launch.
class ResetEverything {
  ResetEverything(this._ref);

  final Ref _ref;

  /// Erases everything, in the order of R10, so that a failure leaves
  /// either the whole budget or none of it. Throws, having erased nothing,
  /// when the notifications cannot be cancelled or the budget erased.
  ///
  /// Once the budget is gone, the router sends to the first launch: the
  /// intro slides, then Welcome (R11).
  Future<void> run() async {
    try {
      // 1. Notifications off and all cancelled, shown ones included.
      _ref.read(notificationSettingsProvider.notifier).stopForReset();
      await _ref.read(notificationSchedulerProvider).cancelAll();
      // 2. The budget, in one transaction.
      await _ref.read(repositoryProvider).eraseEverything();
    } on Object {
      // Nothing erased: the notifications come back as they were saved.
      _ref.invalidate(notificationSettingsProvider);
      rethrow;
    }

    // 3. Every device preference, not a list of keys: one added later is
    // erased too. Then a downloaded update. If either fails, the app still
    // goes to the first launch.
    try {
      await _ref.read(sharedPreferencesProvider).clear();
    } on Object catch (error, stack) {
      _report(error, stack);
    }
    await _forgetUpdate();

    // 4. What the app holds in memory, read again from the cleared
    // preferences. The budget's own providers follow the database.
    _ref
      ..invalidate(appSettingsProvider)
      ..invalidate(notificationSettingsProvider)
      ..invalidate(notificationsBlockedProvider)
      ..invalidate(notificationRouteProvider)
      ..invalidate(introSeenProvider)
      ..invalidate(automaticUpdateChecksProvider)
      ..invalidate(finishSetupProvider)
      ..invalidate(reportsRangeProvider)
      ..invalidate(csvMappingStoreProvider)
      ..invalidate(selectedPeriodStartProvider);
  }

  /// Stops a download in progress, as closing its connection does, and
  /// deletes a downloaded update not yet installed (R8).
  Future<void> _forgetUpdate() async {
    _ref
      ..invalidate(updateControllerProvider)
      ..invalidate(updateHttpClientProvider);
    if (!_ref.read(updaterEnabledProvider)) return;
    try {
      final directory = await _ref
          .read(updatePlatformProvider)
          .updatesDirectory();
      await _ref.read(updateServiceProvider).clearDownloads(directory);
    } on Object catch (error, stack) {
      _report(error, stack);
    }
  }

  static void _report(Object error, StackTrace stack) {
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
  }
}
