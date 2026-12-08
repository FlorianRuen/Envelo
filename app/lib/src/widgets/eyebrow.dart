import 'package:material_ui/material_ui.dart';

/// A small label in capitals above a value or a group: AVAILABLE, PER DAY,
/// APPEARANCE (spec 0004, R1).
///
/// Screen readers read the text as written, not letter by letter.
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {this.color, super.key});

  final String text;

  /// The muted text colour by default.
  final Color? color;

  /// The style of an eyebrow, for widgets that draw one themselves.
  static TextStyle styleOf(BuildContext context, {Color? color}) {
    final theme = Theme.of(context);
    return theme.textTheme.labelSmall!.copyWith(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.3,
      color: color ?? theme.colorScheme.onSurfaceVariant,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      // Dart's upper case follows Unicode rules, which suit English and
      // French: "à allouer" gives "À ALLOUER".
      text.toUpperCase(),
      style: styleOf(context, color: color),
      semanticsLabel: text,
    );
  }
}
