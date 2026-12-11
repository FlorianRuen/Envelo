import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'eyebrow.dart';

/// An eyebrow and a chevron that fold a group away (spec 0008): the
/// archived envelopes ("Archived · 2", R9a), the ended recurring payments
/// (R22).
class FoldHeader extends StatelessWidget {
  const FoldHeader({
    required this.title,
    required this.open,
    required this.onTap,
    super.key,
  });

  final String title;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      expanded: open,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.field),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.xs),
            child: Row(
              children: [
                Expanded(child: Eyebrow(title)),
                Icon(
                  open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                  color: muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
