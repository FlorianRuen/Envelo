import 'package:envelo_core/envelo_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../notifications/notification_settings.dart';
import '../../routing/router.dart';
import '../../theme/tokens.dart';
import '../../widgets/eyebrow.dart';
import '../../widgets/fitted_label.dart';
import '../../widgets/round_icon_button.dart';
import '../../widgets/row_card.dart';

/// "On" or "Off", the value of the Notifications row of Settings (spec
/// 0012, R1).
String notificationsValue(AppLocalizations l10n, NotificationSettings s) =>
    s.enabled ? l10n.settingsOn : l10n.settingsOff;

/// The Notifications page (spec 0012, R1, R2): the main switch, then, when
/// it is on, the three kinds, when upcoming payments are announced and the
/// time. Blocked, a line says why, with a button to the phone's settings.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _pickTime(
    BuildContext context,
    WidgetRef ref,
    NotificationSettings settings,
  ) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: settings.hour, minute: settings.minute),
    );
    if (time == null) return;
    await ref
        .read(notificationSettingsProvider.notifier)
        .save(settings.copyWith(hour: time.hour, minute: time.minute));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final settings = ref.watch(notificationSettingsProvider);
    final blocked = ref.watch(notificationsBlockedProvider);
    final controller = ref.read(notificationSettingsProvider.notifier);

    Widget kind(
      IconData icon,
      String title,
      bool value,
      NotificationSettings Function(bool) change,
    ) => RowCard(
      child: SwitchListTile(
        secondary: IconDisc(icon),
        title: Text(title),
        value: value,
        onChanged: (on) => controller.save(change(on)),
      ),
    );

    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: settings.hour, minute: settings.minute),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.s,
            Space.screen,
            Space.xl,
          ),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: RoundIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(Routes.settings),
              ),
            ),
            const SizedBox(height: Space.m),
            Semantics(
              header: true,
              child: FittedLabel(
                l10n.notificationsTitle,
                style: theme.textTheme.headlineLarge,
                alignment: AlignmentDirectional.centerStart,
              ),
            ),
            const SizedBox(height: Space.l),
            RowCard(
              child: SwitchListTile(
                secondary: const IconDisc(Icons.notifications_rounded),
                title: Text(l10n.notificationsMain),
                subtitle: Text(l10n.notificationsMainHint),
                value: settings.enabled,
                onChanged: (on) =>
                    on ? controller.turnOn() : controller.turnOff(),
              ),
            ),
            if (blocked)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.xs,
                  Space.xs,
                  Space.xs,
                  Space.s,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        l10n.notificationsBlocked,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.error,
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.xs),
                    // Android no longer asks once refused twice: its
                    // settings are the way back; on return, the switch goes
                    // on if they were allowed there (#113).
                    OutlinedButton.icon(
                      onPressed: controller.openPhoneSettings,
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: Text(l10n.notificationsOpenPhoneSettings),
                    ),
                  ],
                ),
              ),
            if (settings.enabled) ...[
              const SizedBox(height: Space.s),
              kind(
                Icons.event_repeat_rounded,
                l10n.notificationsUpcoming,
                settings.upcomingPayments,
                (on) => settings.copyWith(upcomingPayments: on),
              ),
              kind(
                Icons.mail_rounded,
                l10n.notificationsEnvelopes,
                settings.envelopes,
                (on) => settings.copyWith(envelopes: on),
              ),
              kind(
                Icons.autorenew_rounded,
                l10n.notificationsSubscriptions,
                settings.subscriptions,
                (on) => settings.copyWith(subscriptions: on),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.xs,
                  Space.l,
                  0,
                  Space.m - 2,
                ),
                child: Semantics(
                  header: true,
                  child: Eyebrow(l10n.notificationsWhenEyebrow),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<PaymentNoticeDay>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: PaymentNoticeDay.dayBefore,
                      label: FittedLabel(l10n.notificationsDayBefore),
                    ),
                    ButtonSegment(
                      value: PaymentNoticeDay.onTheDay,
                      label: FittedLabel(l10n.notificationsOnTheDay),
                    ),
                  ],
                  selected: {settings.noticeDay},
                  onSelectionChanged: (selection) => controller.save(
                    settings.copyWith(noticeDay: selection.single),
                  ),
                ),
              ),
              const SizedBox(height: Space.s),
              RowCard(
                child: ListTile(
                  leading: const IconDisc(Icons.schedule_rounded),
                  title: Text(l10n.notificationsTime),
                  subtitle: Text(time),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _pickTime(context, ref, settings),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
