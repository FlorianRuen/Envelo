import 'package:material_ui/material_ui.dart';

import 'round_icon_button.dart';

/// The top of a full-height editor (spec 0008, R15, R25): a close button
/// and the title, centred.
class EditorHeader extends StatelessWidget {
  const EditorHeader({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final material = MaterialLocalizations.of(context);
    return Row(
      children: [
        RoundIconButton(
          icon: Icons.close_rounded,
          tooltip: material.closeButtonTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        ),
        // Keeps the title in the middle.
        const SizedBox(width: 48),
      ],
    );
  }
}
