import 'package:envelo_data/envelo_data.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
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

    Widget sectionTitle(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navSettings)),
      body: ListView(
        children: [
          sectionTitle(l10n.settingsAppearance),
          ListTile(
            title: Text(l10n.settingsTheme),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: const Icon(Icons.brightness_auto_rounded),
                    label: FittedLabel(l10n.themeSystem),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: const Icon(Icons.light_mode_rounded),
                    label: FittedLabel(l10n.themeLight),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: const Icon(Icons.dark_mode_rounded),
                    label: FittedLabel(l10n.themeDark),
                  ),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (selection) =>
                    controller.setThemeMode(selection.single),
              ),
            ),
          ),
          Builder(
            builder: (context) {
              final picker = DropdownButton<String?>(
                value: settings.locale?.languageCode,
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
              // At a very large text size, the picker goes under the title
              // rather than squeezing it (spec 0002, R22).
              final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
              return ListTile(
                leading: const Icon(Icons.translate_rounded),
                title: Text(l10n.settingsLanguage),
                subtitle: large ? picker : null,
                trailing: large ? null : picker,
              );
            },
          ),
          if (snapshot != null) ...[
            sectionTitle(l10n.settingsBudget),
            ListTile(
              leading: const Icon(Icons.people_outline_rounded),
              title: Text(l10n.householdAndIncome),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push(Routes.household),
            ),
            ListTile(
              leading: const Icon(Icons.event_repeat_rounded),
              title: Text(l10n.periodStart),
              subtitle: Text(
                snapshot.periodRule.startDay == 1
                    ? l10n.periodFirstOfMonth
                    : l10n.periodStartsOnDay(snapshot.periodRule.startDay),
              ),
              onTap: () => _editPeriodStart(context, ref, snapshot),
            ),
            ListTile(
              leading: const Icon(Icons.payments_rounded),
              title: Text(l10n.currency),
              subtitle: Text(l10n.currencyFixedHint),
              trailing: Text(snapshot.currency.code),
            ),
            sectionTitle(l10n.settingsData),
            ListTile(
              leading: const Icon(Icons.save_alt_rounded),
              title: Text(l10n.exportBackup),
              subtitle: Text(l10n.exportBackupHint),
              onTap: () => exportBackup(context, ref),
            ),
            ListTile(
              leading: const Icon(Icons.restore_rounded),
              title: Text(l10n.restoreBackup),
              subtitle: Text(l10n.restoreBackupHint),
              onTap: () => restoreBackup(context, ref),
            ),
          ],
          sectionTitle(l10n.settingsAbout),
          ListTile(
            leading: const Icon(Icons.info_outline_rounded),
            title: Text(l10n.appTitle),
            subtitle: Text(
              '${l10n.aboutVersion(appVersion)}\n${l10n.aboutLicense}',
            ),
            isThreeLine: true,
          ),
          const UpdateTile(),
        ],
      ),
    );
  }
}
