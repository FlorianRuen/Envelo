import 'package:envelo_core/envelo_core.dart';

import '../../formatting/date_format.dart';
import '../../theme/tokens.dart';
import '../../widgets/eyebrow.dart';
import '../../widgets/money.dart';
import '../../widgets/pill.dart';
import '../../widgets/round_icon_button.dart';
import '../../widgets/row_card.dart';

import 'package:envelo_data/envelo_data.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../brand/envelo_mark.dart';
import '../../data/providers.dart';
import '../../routing/router.dart';
import '../../settings/app_settings.dart';
import '../../updates/update_tile.dart';
import 'backup_actions.dart';
import '../../widgets/fitted_label.dart';

/// Version shown in About. Release builds pass it with
/// `--dart-define=ENVELO_VERSION=x.y.z`.
const appVersion = String.fromEnvironment(
  'ENVELO_VERSION',
  defaultValue: 'dev',
);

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
                  leading: const IconDisc(Icons.save_alt_rounded),
                  title: Text(l10n.exportBackup),
                  subtitle: Text(l10n.exportBackupHint),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => exportBackup(context, ref),
                ),
              ),
              RowCard(
                child: ListTile(
                  leading: const IconDisc(Icons.account_balance_rounded),
                  title: Text(l10n.settingsImport),
                  subtitle: Text(l10n.settingsImportHint),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(Routes.importSources),
                ),
              ),
              RowCard(
                child: ListTile(
                  leading: const IconDisc(Icons.restore_rounded),
                  title: Text(l10n.restoreBackup),
                  subtitle: Text(l10n.restoreBackupHint),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => restoreBackup(context, ref),
                ),
              ),
            ],
            group(l10n.settingsAbout),
            RowCard(
              child: ListTile(
                leading: const IconDisc(Icons.auto_awesome_rounded),
                title: Text(l10n.aboutFeatures),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push(Routes.features),
              ),
            ),
            RowCard(
              // The mark beside the tile rather than as its leading: a list
              // tile merges its parts, and the whole row would be read as a
              // picture (spec 0005, R8).
              child: Row(
                children: [
                  const Padding(
                    padding: EdgeInsetsDirectional.only(start: 16),
                    child: EnveloLogo(),
                  ),
                  Expanded(
                    child: ListTile(
                      title: Text(l10n.appTitle),
                      subtitle: Text(
                        '${l10n.aboutVersion(appVersion)}\n'
                        '${l10n.aboutLicense}',
                      ),
                      isThreeLine: true,
                    ),
                  ),
                ],
              ),
            ),
            const UpdateTile(),
          ],
        ),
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
    final initial = members.isEmpty || members.first.isEmpty
        ? null
        : members.first.characters.first.toUpperCase();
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
                ExcludeSemantics(
                  child: CircleAvatar(
                    radius: 29,
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    child: initial == null
                        ? const Icon(Icons.people_rounded)
                        : Text(
                            initial,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: colors.onPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                ),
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
