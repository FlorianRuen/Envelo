import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../routing/router.dart';
import '../../theme/tokens.dart';
import '../../widgets/eyebrow.dart';
import '../../widgets/fitted_label.dart';
import '../../widgets/round_icon_button.dart';
import '../../widgets/row_card.dart';

/// A page opened from Settings, above the navigation bar (spec 0014, R2):
/// a back button returning to Settings, the title, then [children].
class SettingsPage extends StatelessWidget {
  const SettingsPage({required this.title, required this.children, super.key});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                title,
                style: theme.textTheme.headlineLarge,
                alignment: AlignmentDirectional.centerStart,
              ),
            ),
            const SizedBox(height: Space.l),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// The eyebrow of a group of rows: APPEARANCE, IMPORT, BACKUP (spec 0004,
/// R23).
class SettingsGroupTitle extends StatelessWidget {
  const SettingsGroupTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.xs, Space.l, 0, Space.m - 2),
    child: Semantics(header: true, child: Eyebrow(title)),
  );
}

/// A row that opens a web page in another app: an "open in new" icon
/// rather than a chevron (spec 0014, R12, R16).
class LinkRow extends StatelessWidget {
  const LinkRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => RowCard(
    child: ListTile(
      leading: IconDisc(icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: const Icon(Icons.open_in_new_rounded),
      onTap: onTap,
    ),
  );
}
