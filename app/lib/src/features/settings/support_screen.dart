import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../links/links.dart';
import '../../theme/tokens.dart';
import '../../updates/update_controller.dart';
import 'settings_page.dart';

/// Settings → Support (spec 0014, R12): the user guide, the bug report and
/// feature request forms, and the repository, on GitHub. Each opens in
/// another app when tapped (R14, R15).
class SupportScreen extends ConsumerWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final version = ref.watch(currentVersionProvider);
    final language = Localizations.localeOf(context).languageCode;
    return SettingsPage(
      title: l10n.supportTitle,
      children: [
        LinkRow(
          icon: Icons.menu_book_rounded,
          title: l10n.supportGuide,
          subtitle: l10n.supportGuideHint,
          onTap: () =>
              openLink(context, ref, EnveloLinks.userGuide(version, language)),
        ),
        LinkRow(
          icon: Icons.bug_report_rounded,
          title: l10n.supportBug,
          subtitle: l10n.supportBugHint,
          onTap: () => openLink(context, ref, EnveloLinks.bugReport(version)),
        ),
        LinkRow(
          icon: Icons.lightbulb_rounded,
          title: l10n.supportFeature,
          subtitle: l10n.supportFeatureHint,
          onTap: () => openLink(context, ref, EnveloLinks.featureRequest),
        ),
        LinkRow(
          icon: Icons.star_rounded,
          title: l10n.supportStar,
          subtitle: l10n.supportStarHint,
          onTap: () => openLink(context, ref, EnveloLinks.repositoryPage),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.xs, Space.m, Space.xs, 0),
          child: Text(
            l10n.supportFooter,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
