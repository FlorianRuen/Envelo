import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/motion.dart';
import 'envelope_status.dart';

/// How much of an envelope is used: spent (solid) then upcoming (lighter),
/// in the status colour, on a neutral track (spec 0002, R15).
///
/// The bar fills when it appears and moves to its new length when the
/// amounts change (R19), at once when animations are off (R20). Screen
/// readers read the share spent (R23).
class BudgetProgressBar extends StatelessWidget {
  const BudgetProgressBar({required this.summary, this.height = 6, super.key});

  final EnvelopeSummary summary;
  final double height;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = statusColor(context, summary.status);
    final allocated = summary.allocated.minor;

    double share(Money amount) => allocated <= 0
        ? (amount.isPositive ? 1 : 0)
        : (amount.minor / allocated).clamp(0, 1).toDouble();
    final spent = share(summary.spent);
    final used = share(summary.spent + summary.upcoming);
    final percent = allocated <= 0
        ? (summary.spent.isPositive ? 100 : 0)
        : (summary.spent.minor * 100 / allocated).round();

    return Semantics(
      label: l10n.a11yProgress(percent),
      child: TweenAnimationBuilder<(double, double)>(
        tween: _PairTween(begin: (0, 0), end: (spent, used)),
        duration: Motion.of(context, Motion.medium),
        curve: Motion.curve,
        builder: (context, value, _) {
          final (spent, used) = value;
          return ClipRRect(
            borderRadius: BorderRadius.circular(height / 2),
            child: SizedBox(
              height: height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: theme.colorScheme.surfaceContainerHighest),
                  FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: used,
                    child: ColoredBox(color: color.withValues(alpha: 0.35)),
                  ),
                  FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: spent,
                    child: ColoredBox(color: color),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PairTween extends Tween<(double, double)> {
  _PairTween({super.begin, super.end});

  @override
  (double, double) lerp(double t) => (
    begin!.$1 + (end!.$1 - begin!.$1) * t,
    begin!.$2 + (end!.$2 - begin!.$2) * t,
  );
}
