import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'github_release.dart';
import 'release_notes.dart';

/// The notes of [releases], newest first, in the app's language (spec 0007,
/// R11, R12). Each version has its heading when there is more than one.
class ReleaseNotesView extends StatelessWidget {
  const ReleaseNotesView({required this.releases, super.key});

  final List<GithubRelease> releases;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final several = releases.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, release) in releases.indexed) ...[
          if (index > 0) const SizedBox(height: 20),
          if (several)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.updateNotesVersion('${release.version}'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
          ..._blocks(
            context,
            parseReleaseNotes(releaseNotesPart(release.notes, language)),
            empty: l10n.updateNoReleaseNotes,
          ),
        ],
      ],
    );
  }

  static List<Widget> _blocks(
    BuildContext context,
    List<ReleaseNotesBlock> blocks, {
    required String empty,
  }) {
    final theme = Theme.of(context);
    final body = theme.textTheme.bodyMedium;
    if (blocks.isEmpty) return [Text(empty, style: body)];
    return [
      for (final (index, block) in blocks.indexed)
        Padding(
          padding: EdgeInsets.only(top: index == 0 ? 0 : _gapBefore(block)),
          child: switch (block.kind) {
            ReleaseNotesBlockKind.headline ||
            ReleaseNotesBlockKind.heading => Semantics(
              header: true,
              child: Text.rich(
                _span(
                  block,
                  theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            ReleaseNotesBlockKind.bullet => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(child: Text('•  ', style: body)),
                Expanded(child: Text.rich(_span(block, body))),
              ],
            ),
            ReleaseNotesBlockKind.paragraph => Text.rich(_span(block, body)),
          },
        ),
    ];
  }

  static double _gapBefore(ReleaseNotesBlock block) => switch (block.kind) {
    ReleaseNotesBlockKind.bullet => 6,
    _ => 12,
  };

  static TextSpan _span(ReleaseNotesBlock block, TextStyle? style) => TextSpan(
    style: style,
    children: [
      for (final span in block.spans)
        TextSpan(
          text: span.text,
          style: span.bold
              ? const TextStyle(fontWeight: FontWeight.w700)
              : null,
        ),
    ],
  );
}
