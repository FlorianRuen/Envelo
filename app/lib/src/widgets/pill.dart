import 'package:material_ui/material_ui.dart';

/// A short piece of information or an action on a fully round background:
/// "20 days left", "See all", "Near the limit" (spec 0004, R2).
///
/// With [color], the text and icon take it on a light tint of it; otherwise
/// they use the text colour on [background], the card colour by default.
/// With [onTap], it is a button at least 48 high for touch, though it looks
/// smaller.
class Pill extends StatelessWidget {
  const Pill({
    required this.label,
    this.icon,
    this.color,
    this.background,
    this.onTap,
    this.dense = false,
    super.key,
  });

  final String label;
  final IconData? icon;
  final Color? color;
  final Color? background;
  final VoidCallback? onTap;

  /// Smaller text, for a status inside a tile.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = color ?? theme.colorScheme.onSurface;
    final fill =
        background ??
        (color != null
            ? color!.withValues(
                alpha: theme.brightness == Brightness.dark ? 0.18 : 0.12,
              )
            : theme.colorScheme.surfaceContainerLow);
    final style =
        (dense ? theme.textTheme.labelSmall : theme.textTheme.labelMedium)!
            .copyWith(color: foreground, fontWeight: FontWeight.w700);
    final pill = DecoratedBox(
      decoration: ShapeDecoration(color: fill, shape: const StadiumBorder()),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: dense ? 8 : 12,
          vertical: dense ? 4 : 6,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: dense ? 13 : 16, color: foreground),
              const SizedBox(width: 4),
            ],
            Flexible(child: Text(label, style: style)),
          ],
        ),
      ),
    );
    if (onTap == null) return pill;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(widthFactor: 1, child: pill),
        ),
      ),
    );
  }
}
