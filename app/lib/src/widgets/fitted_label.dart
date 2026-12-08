import 'package:material_ui/material_ui.dart';

/// A one-line label that shrinks rather than breaking a word or being cut
/// off, for tight places such as the segments of a [SegmentedButton] at a
/// large text size (spec 0002, R22).
class FittedLabel extends StatelessWidget {
  const FittedLabel(
    this.text, {
    this.style,
    this.alignment = Alignment.center,
    super.key,
  });

  final String text;
  final TextStyle? style;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: alignment,
    child: Text(text, style: style, maxLines: 1, softWrap: false),
  );
}
