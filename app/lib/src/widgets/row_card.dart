import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// A row that stands alone on the screen, such as a setting: a rounded
/// card of its own (spec 0004, R2, R23).
class RowCard extends StatelessWidget {
  const RowCard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.s),
    child: Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.row),
      ),
      child: child,
    ),
  );
}

/// An icon on a disc, at the start of a row (spec 0004, R23).
class IconDisc extends StatelessWidget {
  const IconDisc(this.icon, {this.color, super.key});

  final IconData icon;

  /// The text colour by default.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? colors.surfaceContainerHigh
            : colors.surfaceContainer,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 20, color: color ?? colors.onSurface),
    );
  }
}
