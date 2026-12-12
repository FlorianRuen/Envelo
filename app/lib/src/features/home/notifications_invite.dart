import 'package:envelo_core/envelo_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../notifications/notification_settings.dart';
import '../../notifications/turn_on_notifications.dart';
import '../../settings/app_settings.dart';
import '../../theme/tokens.dart';
import '../../widgets/row_card.dart';
import 'finish_setup.dart';

/// Whether the invitation to turn notifications on was dismissed with "Not
/// now" on this phone (spec 0015, R3). A device setting: not synced, not in
/// the backup.
final notificationsInviteDismissedProvider =
    NotifierProvider<NotificationsInviteDismissedController, bool>(
      NotificationsInviteDismissedController.new,
    );

class NotificationsInviteDismissedController extends Notifier<bool> {
  static const key = 'notifications.inviteDismissed';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  bool build() => _prefs.getBool(key) ?? false;

  /// "Not now": gone for good on this phone.
  Future<void> dismiss() async {
    state = true;
    await _prefs.setBool(key, true);
  }
}

/// Whether Home shows the invitation (spec 0015, R1): notifications are
/// off, were never turned on on this phone, the card was never dismissed,
/// the budget has a recurring payment to announce, and "Finish setting up"
/// is not shown.
final notificationsInviteProvider = Provider<bool>((ref) {
  final settings = ref.watch(notificationSettingsProvider);
  if (settings.enabled) return false;
  if (ref.watch(notificationsInviteDismissedProvider)) return false;
  // Written the first time they are turned on: watching the settings above
  // reads it again when they change.
  if (ref.read(notificationSettingsProvider.notifier).everTurnedOn) {
    return false;
  }
  final finishSetup = ref.watch(finishSetupItemsProvider);
  if (finishSetup != null && !finishSetup.allDone) return false;
  final snapshot = ref.watch(snapshotProvider).value;
  if (snapshot == null) return false;
  return NotificationPlanner.hasPaymentsToAnnounce(
    snapshot.data,
    today: ref.watch(todayProvider),
  );
});

/// The invitation to turn notifications on, on Home, where "Finish setting
/// up" sits (spec 0015, R2 to R5). Nothing when it is not shown; its own
/// space above it when it is.
class NotificationsInviteCard extends ConsumerStatefulWidget {
  const NotificationsInviteCard({super.key});

  @override
  ConsumerState<NotificationsInviteCard> createState() =>
      _NotificationsInviteCardState();
}

class _NotificationsInviteCardState
    extends ConsumerState<NotificationsInviteCard>
    with TurnOnNotifications {
  @override
  Widget build(BuildContext context) {
    // Stays in the tree once the card is gone: the phone's settings may
    // turn notifications on after it went (R5).
    listenForPhone();
    if (!ref.watch(notificationsInviteProvider)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final blocked = ref.watch(notificationsBlockedProvider);

    final card = Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, Space.m, Space.s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconDisc(
                  blocked
                      ? Icons.notifications_off_rounded
                      : Icons.notifications_rounded,
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.notificationsInviteTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.s),
            Semantics(
              liveRegion: blocked,
              child: Text(
                blocked
                    ? l10n.notificationsInviteBlocked
                    : l10n.notificationsInviteText,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: blocked ? colors.error : colors.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: Space.s),
            // Side by side at the end, one under the other when they do not
            // fit (large text).
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: Space.s,
                children: [
                  TextButton(
                    onPressed: () => ref
                        .read(notificationsInviteDismissedProvider.notifier)
                        .dismiss(),
                    child: Text(l10n.notificationsNotNow),
                  ),
                  if (blocked)
                    FilledButton.icon(
                      onPressed: turnOnNotifications,
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: Text(l10n.notificationsOpenPhoneSettings),
                    )
                  else
                    FilledButton(
                      onPressed: turnOnNotifications,
                      child: Text(l10n.notificationsTurnOn),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: Space.m),
      child: card,
    );
  }
}
