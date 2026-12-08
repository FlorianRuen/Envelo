import 'package:material_ui/material_ui.dart';

/// One destination of [FloatingNavBar]: an icon, and its name for screen
/// readers and as a tooltip.
typedef NavDestination = ({IconData icon, String label});

/// The main navigation on phones (spec 0004, R6): a capsule floating above
/// the content, with the destinations as icons and, in the middle, a round
/// accent button for the main action. The current destination sits on a
/// pill.
///
/// The bar has no visible text, so it keeps its size at any text scale;
/// screen readers read each destination's name and whether it is the
/// current one.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    required this.actionLabel,
    required this.onAction,
    super.key,
  });

  /// An even number of destinations: half on each side of the action.
  final List<NavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final String actionLabel;
  final VoidCallback onAction;

  /// Height of the capsule.
  static const height = 68.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final half = destinations.length ~/ 2;

    Widget item(int index) => Expanded(
      child: _Destination(
        destination: destinations[index],
        selected: index == selectedIndex,
        onTap: () => onSelected(index),
      ),
    );

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: ShapeDecoration(
            color: dark ? colors.surfaceContainer : colors.surfaceContainerLow,
            shape: const StadiumBorder(),
            shadows: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.5 : 0.10),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < half; i++) item(i),
              Expanded(
                child: Center(
                  child: MainActionButton(
                    label: actionLabel,
                    onPressed: onAction,
                  ),
                ),
              ),
              for (var i = half; i < destinations.length; i++) item(i),
            ],
          ),
        ),
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  const _Destination({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final NavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Semantics(
      label: destination.label,
      button: true,
      selected: selected,
      excludeSemantics: true,
      // The tooltip's own semantics are left out with the rest: the
      // label above says it once.
      child: Tooltip(
        message: destination.label,
        child: InkResponse(
          onTap: onTap,
          radius: 28,
          child: SizedBox(
            height: FloatingNavBar.height,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 52,
                height: 44,
                decoration: ShapeDecoration(
                  color: selected
                      ? (dark
                            ? colors.surfaceContainerHighest
                            : colors.surfaceContainer)
                      : Colors.transparent,
                  shape: const StadiumBorder(),
                ),
                child: Icon(
                  destination.icon,
                  size: 24,
                  color: selected ? colors.onSurface : colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The round accent "+" of the navigation, with a soft glow of its colour.
class MainActionButton extends StatelessWidget {
  const MainActionButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: label,
      button: true,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: colors.primary.withValues(alpha: 0.35),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: colors.primary,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed,
              child: SizedBox.square(
                dimension: 54,
                child: Icon(
                  Icons.add_rounded,
                  size: 30,
                  color: colors.onPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
