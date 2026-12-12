import 'package:envelo_core/envelo_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'notification_settings.dart';

/// What "Turn on" does, on the Home invitation and on the Notifications row
/// of Settings (spec 0015, R4 to R6).
///
/// It asks Android, as the main switch of the Notifications page does; or,
/// while Android blocks the notifications (#113), it opens the phone's
/// settings, and back in Envelo with them allowed, they are on. Either way,
/// once on, a message says so.
mixin TurnOnNotifications<T extends ConsumerStatefulWidget>
    on ConsumerState<T> {
  /// The phone's settings were opened from here: their outcome is ours.
  var _waitingForPhone = false;

  /// Call from [build]: once notifications come on after the phone's
  /// settings were opened from here, shows the message of R4 (R5).
  void listenForPhone() {
    ref.listen(notificationSettingsProvider.select((s) => s.enabled), (
      before,
      enabled,
    ) {
      if (!_waitingForPhone || !enabled || before == true) return;
      _waitingForPhone = false;
      _confirm();
    });
  }

  /// Turns notifications on (R4), or opens the phone's settings when
  /// Android blocks them (R5).
  Future<void> turnOnNotifications() async {
    final controller = ref.read(notificationSettingsProvider.notifier);
    if (ref.read(notificationsBlockedProvider)) {
      _waitingForPhone = true;
      await controller.openPhoneSettings();
      return;
    }
    // Refused: blocked, and the card or the row says so. Envelo does not
    // open the phone's settings right after a refusal.
    if (await controller.turnOn() && mounted) _confirm();
  }

  /// "Notifications on: the day before each payment, at 9:00. Change this
  /// in Settings.", when that is what they do: turned on again with other
  /// settings, it would not be true.
  void _confirm() {
    final settings = ref.read(notificationSettingsProvider);
    if (settings.pace != NotificationPace.everyDay ||
        settings.noticeDay != PaymentNoticeDay.dayBefore ||
        !settings.upcomingPayments) {
      return;
    }
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: settings.hour, minute: settings.minute),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).notificationsTurnedOn(time)),
      ),
    );
  }
}
