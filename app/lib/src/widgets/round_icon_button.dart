import 'package:material_ui/material_ui.dart';

/// A round button with an icon, on the card colour, for the actions of a
/// screen's header: settings, back, search, add (spec 0004, R7).
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 22),
      style: IconButton.styleFrom(
        backgroundColor: colors.surfaceContainerLow,
        foregroundColor: colors.onSurface,
        fixedSize: const Size.square(44),
        minimumSize: const Size.square(44),
      ),
    );
  }
}
