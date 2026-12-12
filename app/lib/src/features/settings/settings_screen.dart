import 'package:envelo_core/envelo_core.dart';

import '../../formatting/date_format.dart';
import '../../theme/tokens.dart';
import '../../widgets/eyebrow.dart';
import '../../widgets/money.dart';
import '../../widgets/person_avatar.dart';
import '../../widgets/pill.dart';
import '../../widgets/round_icon_button.dart';
import '../../widgets/row_card.dart';

import 'package:envelo_data/envelo_data.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../routing/router.dart';
import '../../settings/app_settings.dart';
import '../../updates/update_controller.dart';
import '../../updates/update_tile.dart';
import '../../notifications/notification_settings.dart';
import '../../notifications/turn_on_notifications.dart';
import 'notifications_screen.dart';
import '../../widgets/fitted_label.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  /// Languages offered, by native name so anyone can find their own.
  static const languages = {'fr': 'Français', 'en': 'English'};

  Future<void> _editPeriodStart(
    BuildContext context,
    WidgetRef ref,
    BudgetSnapshot snapshot,
  ) async {
    final l10n = AppLocalizations.of(context);
    var day = snapshot.periodRule.startDay;
    final chosen = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l10n.periodStart),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButton<int>(
                value: day,
                isExpanded: true,
                onChanged: (value) => setState(() => day = value!),
                items: [
                  for (var d = 1; d <= 31; d++)
                    DropdownMenuItem(
                      value: d,
                      child: Text(
                        d == 1
                            ? l10n.periodFirstOfMonth
                            : l10n.periodStartsOnDay(d),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(l10n.periodStartChangeHint),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, day),
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
    if (chosen != null && chosen != snapshot.periodRule.startDay) {
      await ref.read(repositoryProvider).setPeriodStartDay(chosen);
      ref.read(selectedPeriodStartProvider.notifier).showCurrent();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsProvider);
    final controller = ref.read(appSettingsProvider.notifier);
    final theme = Theme.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    Widget group(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(Space.xs, Space.l, 0, Space.m - 2),
      child: Semantics(header: true, child: Eyebrow(title)),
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
                onPressed: () =>
                    context.canPop() ? context.pop() : context.go(Routes.home),
              ),
            ),
            const SizedBox(height: Space.m),
            Semantics(
              header: true,
              child: FittedLabel(
                l10n.navSettings,
                style: theme.textTheme.headlineLarge,
                alignment: AlignmentDirectional.centerStart,
              ),
            ),
            const SizedBox(height: Space.l),
            if (snapshot != null) _HouseholdCard(snapshot: snapshot),
            group(l10n.settingsAppearance),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: FittedLabel(l10n.themeSystem),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: FittedLabel(l10n.themeLight),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: FittedLabel(l10n.themeDark),
                  ),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (selection) =>
                    controller.setThemeMode(selection.single),
              ),
            ),
            const SizedBox(height: Space.s),
            Builder(
              builder: (context) {
                // At a very large text size, the picker goes under the
                // title rather than squeezing it (spec 0002, R22).
                final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
                final picker = DropdownButton<String?>(
                  value: settings.locale?.languageCode,
                  isExpanded: large,
                  underline: const SizedBox.shrink(),
                  onChanged: (code) =>
                      controller.setLocale(code == null ? null : Locale(code)),
                  items: [
                    DropdownMenuItem(child: Text(l10n.languageSystem)),
                    for (final MapEntry(key: code, value: name)
                        in languages.entries)
                      DropdownMenuItem(value: code, child: Text(name)),
                  ],
                );
                return RowCard(
                  child: ListTile(
                    leading: const IconDisc(Icons.translate_rounded),
                    title: Text(l10n.settingsLanguage),
                    subtitle: large ? picker : null,
                    trailing: large ? null : picker,
                  ),
                );
              },
            ),
            const _NotificationsRow(),
            if (snapshot != null) ...[
              group(l10n.settingsBudget),
              RowCard(
                child: ListTile(
                  leading: const IconDisc(Icons.event_repeat_rounded),
                  title: Text(l10n.periodStart),
                  subtitle: Text(
                    snapshot.periodRule.startDay == 1
                        ? l10n.periodFirstOfMonth
                        : l10n.periodStartsOnDay(snapshot.periodRule.startDay),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _editPeriodStart(context, ref, snapshot),
                ),
              ),
              RowCard(
                child: ListTile(
                  leading: const IconDisc(Icons.payments_rounded),
                  title: Text(l10n.currency),
                  subtitle: Text(l10n.currencyFixedHint),
                  trailing: Text(snapshot.currency.code, style: muted),
                ),
              ),
              group(l10n.settingsData),
              RowCard(
                child: ListTile(
                  leading: const IconDisc(Icons.folder_rounded),
                  title: Text(l10n.settingsDataBackup),
                  subtitle: Text(l10n.settingsDataBackupHint),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.dataBackup),
                ),
              ),
            ],
            group(l10n.appTitle),
            RowCard(
              child: ListTile(
                leading: const IconDisc(Icons.help_rounded),
                title: Text(l10n.settingsSupport),
                subtitle: Text(l10n.settingsSupportHint),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(Routes.support),
              ),
            ),
            RowCard(
              child: ListTile(
                leading: const IconDisc(Icons.info_rounded),
                title: Text(l10n.settingsAbout),
                subtitle: Text(
                  l10n.aboutVersion(ref.watch(currentVersionProvider)),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(Routes.about),
              ),
            ),
            const UpdateTile(),
          ],
        ),
      ),
    );
  }
}

/// The Notifications row (spec 0012, R1; spec 0015, R6): its value, and
/// while notifications are off, a Turn on button. The rest of the row opens
/// the Notifications page.
class _NotificationsRow extends ConsumerStatefulWidget {
  const _NotificationsRow();

  @override
  ConsumerState<_NotificationsRow> createState() => _NotificationsRowState();
}

class _NotificationsRowState extends ConsumerState<_NotificationsRow>
    with TurnOnNotifications {
  @override
  Widget build(BuildContext context) {
    listenForPhone();
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(notificationSettingsProvider);
    final blocked = ref.watch(notificationsBlockedProvider);
    final value = Text(notificationsValue(l10n, settings, blocked: blocked));
    if (settings.enabled) {
      return RowCard(
        child: ListTile(
          leading: const IconDisc(Icons.notifications_rounded),
          title: Text(l10n.settingsNotifications),
          subtitle: value,
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.push(Routes.notifications),
        ),
      );
    }
    // Blocked, it opens the phone's settings (R5).
    final turnOn = FilledButton.tonal(
      onPressed: turnOnNotifications,
      child: Text(l10n.notificationsTurnOn),
    );
    // At a very large text size, the button goes under the value, as the
    // Language row's picker does (spec 0002, R22).
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return RowCard(
      child: ListTile(
        leading: const IconDisc(Icons.notifications_rounded),
        title: Text(l10n.settingsNotifications),
        subtitle: large
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  value,
                  const SizedBox(height: Space.xs),
                  turnOn,
                ],
              )
            : value,
        trailing: large ? null : turnOn,
        onTap: () => context.push(Routes.notifications),
      ),
    );
  }
}

/// The household, as a profile (spec 0004, R22): the first member's
/// initial, the members' names, how long the budget has existed, and its
/// income, envelopes and recurring payments. "Edit" opens Household and
/// income.
class _HouseholdCard extends ConsumerWidget {
  const _HouseholdCard({required this.snapshot});

  final BudgetSnapshot snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final today = ref.watch(todayProvider);
    final members = snapshot.members.map((m) => m.name.trim()).toList();
    final names = switch (members) {
      [] => l10n.householdAndIncome,
      [final only] => only,
      [...final rest, final last] => l10n.householdNames(rest.join(', '), last),
    };
    final summary = BudgetEngine.summarize(
      snapshot.data,
      snapshot.periodOf(today),
      today: today,
    );
    final recurring = snapshot.data.recurringRules
        .where((r) => r.endDate == null || r.endDate! >= today)
        .length;
    final since = _since(snapshot.data);

    // At a very large text size, "Edit" goes with the pills rather than
    // squeezing the names (spec 0002, R22).
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final edit = Pill(
      label: l10n.edit,
      icon: Icons.edit_rounded,
      background: theme.brightness == Brightness.dark
          ? colors.surfaceContainerHigh
          : colors.surfaceContainer,
      onTap: () => context.push(Routes.household),
    );

    Widget stat(IconData icon, String text) => Pill(
      icon: icon,
      label: text,
      background: theme.brightness == Brightness.dark
          ? colors.surfaceContainerHigh
          : colors.surfaceContainer,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PersonAvatar(name: members.firstOrNull),
                const SizedBox(width: Space.m + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        names,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (since != null)
                        Text(
                          l10n.householdMembersSince(
                            members.length,
                            formatMonthYear(context, since),
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                if (!large) ...[const SizedBox(width: Space.s), edit],
              ],
            ),
            const SizedBox(height: Space.m),
            Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                stat(
                  Icons.payments_rounded,
                  l10n.incomePerMonth(money(context, summary.income)),
                ),
                stat(
                  Icons.mail_rounded,
                  l10n.envelopeCount(summary.envelopes.length),
                ),
                stat(
                  Icons.autorenew_rounded,
                  l10n.recurringShortCount(recurring),
                ),
                if (large) edit,
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// The start of the budget's first period: the earliest allocation or
  /// income amount, both dated from it when the budget is set up.
  static CalendarDate? _since(BudgetData data) {
    final dates = [
      for (final a in data.allocations) a.from,
      for (final i in data.incomeAmounts) i.from,
    ];
    if (dates.isEmpty) return null;
    return dates.reduce((a, b) => a < b ? a : b);
  }
}
