import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../settings/app_settings.dart';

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsProvider);
    final controller = ref.read(appSettingsProvider.notifier);
    final theme = Theme.of(context);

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
                segments: [
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: const Icon(Icons.brightness_auto_outlined),
                    label: Text(l10n.themeSystem),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: const Icon(Icons.light_mode_outlined),
                    label: Text(l10n.themeLight),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: const Icon(Icons.dark_mode_outlined),
                    label: Text(l10n.themeDark),
                  ),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (selection) =>
                    controller.setThemeMode(selection.single),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.translate),
            title: Text(l10n.settingsLanguage),
            trailing: DropdownButton<String?>(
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
            ),
          ),
          sectionTitle(l10n.settingsAbout),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(l10n.appTitle),
            subtitle: Text(
              '${l10n.aboutVersion(appVersion)}\n${l10n.aboutLicense}',
            ),
            isThreeLine: true,
          ),
        ],
      ),
    );
  }
}
