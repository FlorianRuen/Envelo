import 'package:material_ui/material_ui.dart';

/// A person as a disc in the accent colour with the first letter of their
/// name, or the household icon without one: the household card of Settings
/// (spec 0004, R22) and the cards of Household and income (spec 0008, R30).
/// Screen readers read the name next to it instead.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({required this.name, this.radius = 29, super.key});

  final String? name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final trimmed = name?.trim() ?? '';
    final initial = trimmed.isEmpty
        ? null
        : trimmed.characters.first.toUpperCase();
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        child: initial == null
            ? const Icon(Icons.people_rounded)
            : Text(
                initial,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: colors.onPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
      ),
    );
  }
}
