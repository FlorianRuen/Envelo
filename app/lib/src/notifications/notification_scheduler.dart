import 'dart:async';
import 'dart:ui';

import 'package:envelo_core/envelo_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../data/providers.dart';
import '../settings/app_settings.dart';
import 'local_notifications.dart';
import 'notification_settings.dart';
import 'notification_texts.dart';

/// Schedules the notifications of the next 30 days, again and again (spec
/// 0012, R4; ADR 0011), at the chosen pace (spec 0015), and sends the
/// envelope alerts of spec 0012, R6.
final notificationSchedulerProvider = Provider<NotificationScheduler>((ref) {
  final scheduler = NotificationScheduler._(ref);
  ref.listen(notificationSettingsProvider, (previous, next) {
    if (previous?.enabled == true && !next.enabled) {
      scheduler._cancelRequested = true;
    }
    scheduler.refresh();
  });
  // A change of the budget: a new snapshot.
  ref.listen(snapshotProvider, (_, _) => scheduler.refresh());
  ref.listen(todayProvider, (_, _) => scheduler.refresh());
  // R11: the texts follow the app's language.
  ref.listen(appSettingsProvider.select((s) => s.locale), (_, _) {
    scheduler.refresh();
  });
  final lifecycle = AppLifecycleListener(onResume: scheduler.refresh);
  ref.onDispose(lifecycle.dispose);
  scheduler.refresh();
  return scheduler;
});

class NotificationScheduler {
  NotificationScheduler._(this._ref);

  /// The time now; tests replace it.
  static DateTime Function() clock = DateTime.now;

  /// Remembers the envelopes already notified: "period start|envelope
  /// id|status", for the current period only (R6).
  static const notifiedKey = 'notifications.notifiedEnvelopes';

  final Ref _ref;
  Future<void>? _running;
  var _again = false;
  var _cancelRequested = false;
  Future<void>? _initialized;

  LocalNotifications get _notifications =>
      _ref.read(localNotificationsProvider);

  /// Cancels and schedules again, once the current run is over.
  void refresh() {
    if (_running != null) {
      _again = true;
      return;
    }
    _running = _run()
        .catchError((Object error, StackTrace stack) {
          // The app closed meanwhile: nothing left to schedule for.
          if (_ref.mounted) _report(error, stack);
        })
        .whenComplete(() {
          _running = null;
          if (_again && _ref.mounted) {
            _again = false;
            refresh();
          }
        });
  }

  Future<void> _run() async {
    final settings = _ref.read(notificationSettingsProvider);
    if (!settings.enabled) {
      if (_cancelRequested) {
        _cancelRequested = false;
        await _initialize();
        await _notifications.cancelScheduled();
      }
      if (_ref.read(notificationsBlockedProvider)) {
        // Perhaps allowed in Android's settings meanwhile: on again, and
        // the change of settings schedules.
        await _initialize();
        await _ref.read(notificationSettingsProvider.notifier).allowedByPhone();
      }
      return;
    }
    await _initialize();
    if (!await _notifications.isPermitted()) {
      // Removed in Android's settings: off, with the line of R2.
      await _ref.read(notificationSettingsProvider.notifier).blockedByPhone();
      return;
    }
    final snapshot = _ref.read(snapshotProvider).value;
    if (snapshot == null) return;
    final today = _ref.read(todayProvider);
    final texts = await _texts();
    await _notifications.setChannels(texts.channelNames);
    await _notifications.cancelScheduled();
    final now = clock();
    final planned = NotificationPlanner.toSchedule(
      snapshot.data,
      settings,
      today: today,
      // A Monday whose time has passed is skipped (spec 0015, R13).
      now: CalendarDate.fromDateTime(now) == today
          ? (hour: now.hour, minute: now.minute)
          : null,
    );
    for (final notification in planned) {
      final at = DateTime(
        notification.date.year,
        notification.date.month,
        notification.date.day,
        notification.hour,
        notification.minute,
      );
      if (!at.isAfter(now)) continue;
      await _notifications.schedule(texts.of(notification), at);
    }
  }

  /// Reset everything (spec 0014, R8, R10): cancels every notification,
  /// scheduled or shown, once a run in progress is over. The settings are
  /// off by then, so nothing is scheduled again.
  Future<void> cancelAll() async {
    await _running;
    await _initialize();
    await _notifications.cancelAll();
  }

  /// R6: after the due recurring payments [posted] were saved, in [before],
  /// the budget as it was, tells about the envelopes they left near the
  /// limit or overspent, once per envelope, status and period, as the pace
  /// asks, in one notification (spec 0015, R10, R11, R15).
  Future<void> afterAutomaticPosting(
    BudgetData before,
    List<Transaction> posted, {
    required CalendarDate today,
  }) async {
    final settings = _ref.read(notificationSettingsProvider);
    if (!settings.sends(NotificationKind.envelopes)) return;
    final alerts = [
      for (final alert in NotificationPlanner.alertsAfterPosting(
        before,
        posted,
        today: today,
      ))
        if (settings.sendsAlert(alert.status)) alert,
    ];
    final prefs = _ref.read(sharedPreferencesProvider);
    final period = before.periodRule.periodContaining(today);
    // Older periods are forgotten.
    final notified = {
      for (final key in prefs.getStringList(notifiedKey) ?? const <String>[])
        if (key.startsWith('${period.start}|')) key,
    };
    final fresh = [
      for (final alert in alerts)
        if (notified.add(
          '${alert.period.start}|${alert.envelope.id}|${alert.status.name}',
        ))
          alert,
    ];
    await prefs.setStringList(notifiedKey, notified.toList()..sort());
    if (fresh.isEmpty) return;
    await _initialize();
    final texts = await _texts();
    await _notifications.setChannels(texts.channelNames);
    await _notifications.show(texts.alerts(fresh));
  }

  /// Prepares the plugin once, and opens the screen of the notification
  /// that started the app, if any (R10).
  Future<void> _initialize() => _initialized ??= () async {
    final routes = _ref.read(notificationRouteProvider.notifier);
    await _notifications.initialize(routes.open);
    final launch = await _notifications.launchPayload();
    if (launch != null) routes.open(launch);
  }();

  Future<NotificationTexts> _texts() async {
    final locale = notificationLocale(
      _ref.read(appSettingsProvider).locale,
      PlatformDispatcher.instance.locales,
    );
    await initializeDateFormatting(locale.toLanguageTag());
    return NotificationTexts(locale);
  }

  static void _report(Object error, StackTrace stack) {
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
  }
}
