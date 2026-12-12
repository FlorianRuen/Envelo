import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/motion.dart';
import 'envelope_status.dart';

/// A gauge of what is left of an envelope, or of the whole budget, on the
/// length of its allocation (spec 0019, R8): what is left (solid), then the
/// recurring payments still to come (the same colour, lighter), in the
/// status colour, then the neutral track, which is what is spent.
///
/// As money is spent the solid part shrinks from its end; when a planned
/// payment is taken its lighter part becomes track and the solid part does
/// not move. Overspent, or with an allocation of 0, the bar is empty;
/// refunds that bring what is left above the allocation make it full.
///
/// The bar fills when it appears and moves to its new length when the
/// amounts change (spec 0002, R19), at once when animations are off (R20).
/// Screen readers read the share left, rounded down: "13 % left" (spec
/// 0019, R17).
class BudgetProgressBar extends StatelessWidget {
  BudgetProgressBar({
    required EnvelopeSummary summary,
    this.height = 6,
    super.key,
  }) : allocated = summary.allocated,
       available = summary.available,
       upcoming = summary.upcoming,
       status = summary.status;

  /// The whole budget of a period (spec 0019, R1).
  BudgetProgressBar.period({
    required PeriodSummary summary,
    this.height = 6,
    super.key,
  }) : allocated = summary.allocated,
       available = summary.available,
       upcoming = summary.upcoming,
       status = summary.status;

  final Money allocated;

  /// What is left: allocated − spent − upcoming.
  final Money available;
  final Money upcoming;
  final EnvelopeStatus status;
  final double height;

  /// The share left, in percent, rounded down; 1 when something under 1 %
  /// is left; 0 when nothing is left, when overspent or with no allocation.
  static int percentLeft(Money allocated, Money available) {
    if (!allocated.isPositive || !available.isPositive) return 0;
    final percent = available.minor * 100 ~/ allocated.minor;
    return percent == 0 ? 1 : percent;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = statusColor(context, status);
    final allocated = this.allocated.minor;

    double share(Money amount) => allocated <= 0 || available.isNegative
        ? 0
        : (amount.minor / allocated).clamp(0, 1).toDouble();
    final left = share(available);
    final withToCome = share(available + upcoming);

    return Semantics(
      label: l10n.a11yProgressLeft(percentLeft(this.allocated, available)),
      child: TweenAnimationBuilder<(double, double)>(
        tween: _PairTween(begin: (0, 0), end: (left, withToCome)),
        duration: Motion.of(context, Motion.medium),
        curve: Motion.curve,
        builder: (context, value, _) {
          final (left, withToCome) = value;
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
                    widthFactor: withToCome,
                    child: ColoredBox(color: color.withValues(alpha: 0.35)),
                  ),
                  FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: left,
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
