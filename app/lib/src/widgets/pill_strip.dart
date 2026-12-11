import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Scrolls the row that holds [item] sideways so that [item] is in its
/// middle, without moving the screen up or down.
void scrollIntoRow(BuildContext item) {
  final object = item.findRenderObject();
  if (object == null) return;
  Scrollable.maybeOf(
    item,
    axis: Axis.horizontal,
  )?.position.ensureVisible(object, alignment: 0.5);
}

/// A choice among many as pills in a row that scrolls sideways (spec 0008,
/// R3): the due day, the month. The chosen one is an inverted pill (spec
/// 0004, R3), scrolled into view when the row appears.
class PillStrip<T> extends StatefulWidget {
  const PillStrip({
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    super.key,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) labelOf;
  final ValueChanged<T> onSelected;

  @override
  State<PillStrip<T>> createState() => _PillStripState<T>();
}

class _PillStripState<T> extends State<PillStrip<T>> {
  final _selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final selected = _selectedKey.currentContext;
      if (selected != null && selected.mounted) scrollIntoRow(selected);
    });
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    clipBehavior: Clip.none,
    child: Row(
      children: [
        for (final value in widget.values)
          Padding(
            key: value == widget.selected ? _selectedKey : null,
            padding: const EdgeInsetsDirectional.only(end: Space.s),
            child: ChoiceChip(
              showCheckmark: false,
              label: Text(widget.labelOf(value)),
              selected: value == widget.selected,
              onSelected: (_) => widget.onSelected(value),
            ),
          ),
      ],
    ),
  );
}
