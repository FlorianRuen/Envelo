import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'eyebrow.dart';
import 'hero_amount.dart';

/// A small tile: an eyebrow and an amount (spec 0004, R10). Home's PER DAY
/// and TO ALLOCATE, Recurring's PER MONTH and OVER 12 MONTHS (spec 0008,
/// R21).
class SmallTile extends StatelessWidget {
  const SmallTile({
    required this.label,
    required this.amount,
    this.labelColor,
    this.color,
    this.onTap,
    super.key,
  });

  final String label;
  final Money amount;
  final Color? labelColor;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Eyebrow(label, color: labelColor),
            const SizedBox(height: Space.s),
            HeroAmount(amount: amount, size: 28, color: color),
          ],
        ),
      ),
    ),
  );
}
