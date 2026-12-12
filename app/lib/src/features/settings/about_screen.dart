import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../brand/envelo_mark.dart';
import '../../links/links.dart';
import '../../theme/tokens.dart';
import '../../updates/update_controller.dart';
import '../../widgets/row_card.dart';
import '../intro/intro_features.dart';
import 'settings_page.dart';

/// Settings → About (spec 0014, R16): the mark and the version, what
/// Envelo does (the four points of the intro slides, spec 0006, R9), the
/// source code and the license.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );
    return SettingsPage(
      title: l10n.settingsAbout,
      children: [
        RowCard(
          child: Padding(
            padding: const EdgeInsets.all(Space.l),
            child: Column(
              children: [
                const EnveloLogo(size: 72),
                const SizedBox(height: Space.m),
                Text(
                  l10n.appTitle,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Space.xs),
                Text(
                  l10n.aboutVersion(ref.watch(currentVersionProvider)),
                  style: muted,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        SettingsGroupTitle(l10n.aboutFeatures),
        for (final feature in introFeatures) _FeatureCard(feature),
        const SizedBox(height: Space.s),
        LinkRow(
          icon: Icons.code_rounded,
          title: l10n.aboutSourceCode,
          onTap: () => openLink(context, ref, EnveloLinks.repositoryPage),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.xs, Space.m, Space.xs, 0),
          child: Text(
            l10n.aboutLicense,
            style: muted,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

/// One point of the intro: its icon, title and text.
class _FeatureCard extends StatelessWidget {
  const _FeatureCard(this.feature);

  final IntroFeature feature;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return RowCard(
      child: Padding(
        padding: const EdgeInsets.all(Space.l),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(Radii.iconSquare),
              ),
              child: Icon(feature.icon, color: colors.primary),
            ),
            const SizedBox(width: Space.l),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      feature.title(l10n),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    feature.body(l10n),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
