import 'package:envelo/src/notifications/local_notifications.dart';
import 'package:envelo_core/envelo_core.dart';

/// The phone's notifications, recorded rather than shown (spec 0012).
class FakeLocalNotifications implements LocalNotifications {
  FakeLocalNotifications({this.grants = true, this.permitted = true});

  /// The answer to the permission request.
  bool grants;

  /// Whether the permission is granted now.
  bool permitted;

  /// The payload of the notification that started the app.
  String? launch;

  int permissionRequests = 0;

  /// How many times the phone's notification settings were opened.
  int settingsOpens = 0;
  int cancels = 0;

  /// Calls of [cancelAll], which also removes those shown.
  int cancelAlls = 0;
  Map<NotificationChannel, String> channels = const {};

  /// What is scheduled now, by time.
  final scheduled = <(DateTime, NotificationMessage)>[];

  /// What was shown at once.
  final shown = <NotificationMessage>[];

  void Function(String payload)? _onTap;

  /// Taps a notification with [payload].
  void tap(String payload) => _onTap!(payload);

  @override
  Future<void> initialize(void Function(String payload) onTap) async =>
      _onTap = onTap;

  @override
  Future<String?> launchPayload() async => launch;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    permitted = grants;
    return grants;
  }

  @override
  Future<bool> isPermitted() async => permitted;

  @override
  Future<void> openSettings() async => settingsOpens++;

  @override
  Future<void> setChannels(Map<NotificationChannel, String> names) async =>
      channels = names;

  @override
  Future<void> schedule(NotificationMessage message, DateTime at) async =>
      scheduled.add((at, message));

  @override
  Future<void> show(NotificationMessage message) async => shown.add(message);

  @override
  Future<void> cancelScheduled() async {
    cancels++;
    scheduled.clear();
  }

  @override
  Future<void> cancelAll() async {
    cancelAlls++;
    scheduled.clear();
    shown.clear();
  }
}
