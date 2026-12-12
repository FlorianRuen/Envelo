import 'package:envelo_core/envelo_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../settings/app_settings.dart';
import 'local_notifications.dart';

/// The notification settings (spec 0012, R1; spec 0015, R7). They belong to
/// this phone: kept in the device preferences, not synced, not in the
/// backup (R3).
final notificationSettingsProvider =
    NotifierProvider<NotificationSettingsController, NotificationSettings>(
      NotificationSettingsController.new,
    );

class NotificationSettingsController extends Notifier<NotificationSettings> {
  /// The main switch. Written the first time notifications are turned on,
  /// and only then: absent, they were never turned on on this phone (spec
  /// 0015, R1).
  static const enabledKey = 'notifications.enabled';
  static const _upcomingKey = 'notifications.upcomingPayments';
  static const _envelopesKey = 'notifications.envelopes';
  static const _subscriptionsKey = 'notifications.subscriptions';
  static const _noticeDayKey = 'notifications.noticeDay';

  /// Absent: Every day, also for those who turned them on in v0.5.0 (spec
  /// 0015, R7).
  static const _paceKey = 'notifications.pace';

  /// Minutes after midnight.
  static const _timeKey = 'notifications.time';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  NotificationSettings build() {
    const defaults = NotificationSettings();
    final time = _prefs.getInt(_timeKey);
    return NotificationSettings(
      enabled: _prefs.getBool(enabledKey) ?? defaults.enabled,
      upcomingPayments:
          _prefs.getBool(_upcomingKey) ?? defaults.upcomingPayments,
      envelopes: _prefs.getBool(_envelopesKey) ?? defaults.envelopes,
      subscriptions:
          _prefs.getBool(_subscriptionsKey) ?? defaults.subscriptions,
      noticeDay:
          PaymentNoticeDay.values.asNameMap()[_prefs.getString(
            _noticeDayKey,
          )] ??
          defaults.noticeDay,
      pace:
          NotificationPace.values.asNameMap()[_prefs.getString(_paceKey)] ??
          defaults.pace,
      hour: time == null ? defaults.hour : time ~/ 60,
      minute: time == null ? defaults.minute : time % 60,
    );
  }

  /// Saves [settings]; the scheduler follows (R4).
  Future<void> save(NotificationSettings settings) async {
    state = settings;
    await _prefs.setBool(enabledKey, settings.enabled);
    await _prefs.setBool(_upcomingKey, settings.upcomingPayments);
    await _prefs.setBool(_envelopesKey, settings.envelopes);
    await _prefs.setBool(_subscriptionsKey, settings.subscriptions);
    await _prefs.setString(_noticeDayKey, settings.noticeDay.name);
    await _prefs.setString(_paceKey, settings.pace.name);
    await _prefs.setInt(_timeKey, settings.hour * 60 + settings.minute);
  }

  /// Turns the main switch on, after asking Android for the permission
  /// (R2). Refused, the switch stays off and the page says why. Returns
  /// whether notifications are on.
  Future<bool> turnOn() async {
    final granted = await ref
        .read(localNotificationsProvider)
        .requestPermission();
    ref.read(notificationsBlockedProvider.notifier).set(!granted);
    if (granted) await save(state.copyWith(enabled: true));
    return granted;
  }

  /// Whether notifications were ever turned on on this phone, v0.5.0
  /// included (spec 0015, R1).
  bool get everTurnedOn => _prefs.containsKey(enabledKey);

  /// Turns the main switch off: every scheduled notification is cancelled.
  Future<void> turnOff() async {
    ref.read(notificationsBlockedProvider.notifier).set(false);
    await save(state.copyWith(enabled: false));
  }

  /// Reset everything (spec 0014, R10): off on this run of the app, so that
  /// nothing is scheduled while the budget is erased, but not saved: if the
  /// erase fails, invalidating this provider brings the settings back.
  void stopForReset() => state = state.copyWith(enabled: false);

  /// The permission was removed in Android's settings: the main switch goes
  /// off and the page says why (spec 0012, edge cases).
  Future<void> blockedByPhone() async {
    ref.read(notificationsBlockedProvider.notifier).set(true);
    await save(state.copyWith(enabled: false));
  }

  /// Opens the phone's notification settings, from the line of R2.
  Future<void> openPhoneSettings() =>
      ref.read(localNotificationsProvider).openSettings();

  /// After a refusal, back in Envelo: if the permission is now allowed in
  /// Android's settings, the main switch goes on (#113). Android does not
  /// ask again once the permission was refused twice, so this is the only
  /// way back.
  Future<void> allowedByPhone() async {
    if (state.enabled || !ref.read(notificationsBlockedProvider)) return;
    if (!await ref.read(localNotificationsProvider).isPermitted()) return;
    ref.read(notificationsBlockedProvider.notifier).set(false);
    await save(state.copyWith(enabled: true));
  }
}

/// Whether Android refused or removed the permission, for the line of R2.
final notificationsBlockedProvider =
    NotifierProvider<NotificationsBlockedController, bool>(
      NotificationsBlockedController.new,
    );

class NotificationsBlockedController extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool blocked) => state = blocked;
}

/// The route a tapped notification asks to open (R10), until the app opens
/// it.
final notificationRouteProvider =
    NotifierProvider<NotificationRouteController, String?>(
      NotificationRouteController.new,
    );

class NotificationRouteController extends Notifier<String?> {
  @override
  String? build() => null;

  void open(String route) => state = route;

  /// The route to open now, cleared.
  String? take() {
    final route = state;
    state = null;
    return route;
  }
}
