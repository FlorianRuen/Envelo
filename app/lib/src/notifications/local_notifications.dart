import 'package:envelo_core/envelo_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// A notification ready for the phone: its texts, already in the app's
/// language, and where tapping it leads.
@immutable
class NotificationMessage {
  const NotificationMessage({
    required this.id,
    required this.kind,
    required this.title,
    required this.payload,
    this.body,
    this.lines = const [],
  });

  /// The same notification keeps the same id when it is scheduled again.
  final int id;

  /// Its Android channel (spec 0012, R9).
  final NotificationKind kind;
  final String title;
  final String? body;

  /// One line per payment when the notification is expanded; empty for a
  /// notification of one line.
  final List<String> lines;

  /// The route tapping it opens (R10).
  final String payload;

  @override
  String toString() => 'NotificationMessage($id, $kind, $title, $payload)';
}

/// The phone's notifications, behind an interface so that tests replace
/// the plugin (ADR 0011).
abstract interface class LocalNotifications {
  /// Prepares the notifications; [onTap] gets the payload of a notification
  /// tapped while Envelo runs. Safe to call more than once.
  Future<void> initialize(void Function(String payload) onTap);

  /// The payload of the notification that started Envelo, if one did.
  Future<String?> launchPayload();

  /// Asks Android for the permission (Android 13 and later). True when it is
  /// granted.
  Future<bool> requestPermission();

  /// Whether Envelo may show notifications.
  Future<bool> isPermitted();

  /// Opens the phone's notification settings for Envelo, where a refused
  /// permission can be allowed: Android no longer asks once it was refused
  /// twice.
  Future<void> openSettings();

  /// Creates the three channels, or renames them, with [names] (R9, R11).
  Future<void> setChannels(Map<NotificationKind, String> names);

  /// Schedules [message] at [at], a local time.
  Future<void> schedule(NotificationMessage message, DateTime at);

  /// Shows [message] now.
  Future<void> show(NotificationMessage message);

  /// Cancels every scheduled notification; those already shown stay.
  Future<void> cancelScheduled();

  /// Cancels every notification, scheduled or shown, and forgets the saved
  /// schedule: Reset everything (spec 0014, R8).
  Future<void> cancelAll();
}

/// The phone's notifications: the plugin on Android, nothing elsewhere yet.
final localNotificationsProvider = Provider<LocalNotifications>(
  (ref) => defaultTargetPlatform == TargetPlatform.android
      ? PluginLocalNotifications()
      : const NoLocalNotifications(),
);

/// Android's notifications, with `flutter_local_notifications` (ADR 0011).
class PluginLocalNotifications implements LocalNotifications {
  /// Envelo's own Android code, in `MainActivity.kt`.
  static const _settingsChannel = MethodChannel(
    'io.github.florianruen.envelo/notification_settings',
  );

  final _plugin = FlutterLocalNotificationsPlugin();
  var _names = <NotificationKind, String>{};
  Future<void>? _initialized;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  static String channelId(NotificationKind kind) => switch (kind) {
    NotificationKind.upcomingPayments => 'upcoming_payments',
    NotificationKind.envelopes => 'envelopes',
    NotificationKind.subscriptions => 'subscriptions',
  };

  @override
  Future<void> initialize(void Function(String payload) onTap) =>
      _initialized ??= () async {
        tz_data.initializeTimeZones();
        await _plugin.initialize(
          settings: const InitializationSettings(
            // The launcher icon's monochrome layer (spec 0005).
            android: AndroidInitializationSettings(
              '@mipmap/ic_launcher_monochrome',
            ),
          ),
          onDidReceiveNotificationResponse: (response) {
            final payload = response.payload;
            if (payload != null) onTap(payload);
          },
        );
      }();

  @override
  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    return details.notificationResponse?.payload;
  }

  @override
  Future<bool> requestPermission() async =>
      await _android?.requestNotificationsPermission() ?? false;

  @override
  Future<bool> isPermitted() async =>
      await _android?.areNotificationsEnabled() ?? false;

  @override
  Future<void> openSettings() => _settingsChannel.invokeMethod<void>('open');

  @override
  Future<void> setChannels(Map<NotificationKind, String> names) async {
    _names = names;
    for (final MapEntry(key: kind, value: name) in names.entries) {
      await _android?.createNotificationChannel(
        AndroidNotificationChannel(channelId(kind), name),
      );
    }
  }

  NotificationDetails _details(NotificationMessage message) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId(message.kind),
          _names[message.kind] ?? channelId(message.kind),
          // On a locked phone that hides sensitive content, only "Envelo"
          // shows (R9).
          visibility: NotificationVisibility.private,
          styleInformation: message.lines.isEmpty
              ? BigTextStyleInformation(message.body ?? '')
              : InboxStyleInformation(
                  message.lines,
                  contentTitle: message.title,
                ),
        ),
      );

  @override
  Future<void> schedule(NotificationMessage message, DateTime at) =>
      _plugin.zonedSchedule(
        id: message.id,
        // The local time, as UTC: no time zone database is consulted
        // (ADR 0011). A change of zone is caught at the next start.
        scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
        notificationDetails: _details(message),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: message.title,
        body: message.body,
        payload: message.payload,
      );

  @override
  Future<void> show(NotificationMessage message) => _plugin.show(
    id: message.id,
    title: message.title,
    body: message.body,
    notificationDetails: _details(message),
    payload: message.payload,
  );

  @override
  Future<void> cancelScheduled() => _plugin.cancelAllPendingNotifications();

  @override
  Future<void> cancelAll() => _plugin.cancelAll();
}

/// No notifications: platforms Envelo does not notify on yet. Turning them
/// on is refused.
class NoLocalNotifications implements LocalNotifications {
  const NoLocalNotifications();

  @override
  Future<void> initialize(void Function(String payload) onTap) async {}

  @override
  Future<String?> launchPayload() async => null;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<bool> isPermitted() async => false;

  @override
  Future<void> openSettings() async {}

  @override
  Future<void> setChannels(Map<NotificationKind, String> names) async {}

  @override
  Future<void> schedule(NotificationMessage message, DateTime at) async {}

  @override
  Future<void> show(NotificationMessage message) async {}

  @override
  Future<void> cancelScheduled() async {}

  @override
  Future<void> cancelAll() async {}
}
