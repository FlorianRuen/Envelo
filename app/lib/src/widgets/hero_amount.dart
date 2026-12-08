import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';

import '../formatting/money_format.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import 'money.dart';

/// The one big amount of a screen (spec 0002, R1, R6, R7, R15), with one
/// line of context under it: "left to spend", "≈ €65 per day".
///
/// Cents are smaller (`1 245,30 €` with `,30` smaller). The amount counts
/// to its new value when it changes (R19), and shrinks to stay on one line
/// rather than being cut off (R22).
class HeroAmount extends StatelessWidget {
  const HeroAmount({
    required this.amount,
    this.caption,
    this.color,
    this.textAlign = TextAlign.start,
    super.key,
  });

  final Money amount;
  final String? caption;

  /// The amount's colour; the theme's text colour by default.
  final Color? color;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final centred = textAlign == TextAlign.center;
    return Column(
      crossAxisAlignment: centred
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: centred
              ? Alignment.center
              : AlignmentDirectional.centerStart,
          child: AnimatedMoney(
            amount: amount,
            builder: (context, value) => _amountText(context, value),
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: Space.xs),
          Text(
            caption!,
            textAlign: textAlign,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  Widget _amountText(BuildContext context, Money value) {
    final style = Theme.of(context).textTheme.displaySmall!
        .copyWith(color: color);
    final formatted = money(context, value);
    final parts = splitDecimals(
      formatted,
      Localizations.localeOf(context).toLanguageTag(),
    );
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: parts.whole),
          TextSpan(
            text: parts.decimals,
            style: style.copyWith(fontSize: style.fontSize! * 0.55),
          ),
          TextSpan(text: parts.rest),
        ],
      ),
      style: style,
      maxLines: 1,
      semanticsLabel: formatted,
    );
  }
}

/// Builds [amount], counting from the previous value to the new one when
/// it changes (R19), at once when animations are off (R20). The first
/// build shows the amount as it is.
class AnimatedMoney extends StatelessWidget {
  const AnimatedMoney({required this.amount, required this.builder, super.key});

  final Money amount;
  final Widget Function(BuildContext context, Money value) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: amount.minor.toDouble()),
    duration: Motion.of(context, Motion.long),
    curve: Motion.curve,
    builder: (context, minor, _) =>
        builder(context, Money(minor.round(), amount.currency)),
  );
}
