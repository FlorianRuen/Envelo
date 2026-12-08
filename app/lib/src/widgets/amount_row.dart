import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'money.dart';

/// A label on the left and an amount on the right, with an optional
/// secondary line under the label (spec 0002, R15): totals, incomes,
/// recurring payments.
class AmountRow extends StatelessWidget {
  const AmountRow({
    required this.label,
    required this.amount,
    this.secondary,
    this.strong = false,
    this.amountColor,
    super.key,
  });

  final String label;
  final Money amount;
  final String? secondary;

  /// A total: label and amount in the amount style rather than body text.
  final bool strong;
  final Color? amountColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final labelStyle = strong ? text.titleMedium : text.bodyLarge;
    final amountStyle = (strong ? text.titleMedium : text.bodyLarge)?.copyWith(
      color: amountColor,
      fontWeight: FontWeight.w600,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: labelStyle),
                if (secondary != null)
                  Text(
                    secondary!,
                    style: text.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: Space.l),
          Text(money(context, amount), style: amountStyle),
        ],
      ),
    );
  }
}
