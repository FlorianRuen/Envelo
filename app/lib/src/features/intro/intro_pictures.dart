import 'dart:math' as math;

import 'package:envelo_core/envelo_core.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../brand/envelo_mark.dart';
import '../../formatting/date_format.dart';
import '../../formatting/money_format.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/money.dart';
import '../setup/onboarding_screen.dart' show defaultCurrencyFor;

/// The moving picture of an intro slide (spec 0006, R4, R5): drawn by the
/// app, in its colours, light or dark. It plays once, in [duration], when
/// [play] turns true, then stays still; with animations turned off, it
/// shows its last frame at once (R6).
class IntroPicture extends StatefulWidget {
  const IntroPicture({required this.index, required this.play, super.key});

  /// Which slide: 0 to 3.
  final int index;

  /// Whether the slide has been the current one.
  final bool play;

  /// At most 1.5 s (R5).
  static const duration = Duration(milliseconds: 1400);

  @override
  State<IntroPicture> createState() => _IntroPictureState();
}

class _IntroPictureState extends State<IntroPicture>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: IntroPicture.duration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _start();
  }

  @override
  void didUpdateWidget(IntroPicture oldWidget) {
    super.didUpdateWidget(oldWidget);
    _start();
  }

  void _start() {
    if (!widget.play || _controller.isAnimating || _controller.value == 1) {
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currency = defaultCurrencyFor(
      View.of(context).platformDispatcher.locale,
    );
    // Drawn on a fixed canvas, scaled to the room the slide gives it. The
    // text in it is part of the drawing: it does not grow with the system
    // text size, and screen readers skip it (R7).
    return MediaQuery.withNoTextScaling(
      child: FittedBox(
        child: SizedBox(
          width: _width,
          height: _height,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  _Backdrop(t: t),
                  ...switch (widget.index) {
                    0 => _envelopes(context, t, currency),
                    1 => _recurring(context, t, currency),
                    2 => _private(context, t),
                    _ => _updates(context, t, currency),
                  },
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

const _width = 300.0;
const _height = 240.0;

/// The part of [t] between [from] and [to], from 0 to 1, through [curve].
double _phase(
  double t,
  double from,
  double to, [
  Curve curve = Curves.easeOutCubic,
]) => curve.transform(((t - from) / (to - from)).clamp(0, 1));

double _lerp(double a, double b, double t) => a + (b - a) * t;

/// An example amount, whole: "180 €", "$180".
String _whole(BuildContext context, int units, Currency currency) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final parts = splitDecimals(
    money(context, Money(units * currency.minorPerMajor, currency)),
    locale,
  );
  return '${parts.whole}${parts.rest}';
}

/// A soft circle of the accent behind the picture, and two small dots that
/// appear at the end.
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dots = _phase(t, 0.65, 0.95, Curves.easeOutBack);
    Widget dot(double size, Color color) => Transform.scale(
      scale: dots,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
    return Positioned.fill(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Center(
            child: Container(
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: 30,
            top: 30,
            child: dot(12, BrandColors.coin.withValues(alpha: 0.8)),
          ),
          Positioned(
            right: 34,
            top: 70,
            child: dot(8, colors.primary.withValues(alpha: 0.45)),
          ),
          Positioned(
            right: 54,
            bottom: 18,
            child: dot(10, BrandColors.coin.withValues(alpha: 0.5)),
          ),
        ],
      ),
    );
  }
}

/// A card of the picture: the app's card colour and corners, a soft shadow.
class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = 12});

  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Radii.row),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: theme.brightness == Brightness.dark ? 0.4 : 0.08,
            ),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// A progress bar as the app draws it (spec 0002), filled to [value].
class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.color});

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(3),
    child: SizedBox(
      height: 6,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
          ),
          FractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: value.clamp(0, 1),
            child: ColoredBox(color: color),
          ),
        ],
      ),
    ),
  );
}

/// An envelope as a row: its icon, its name, what is left, its bar.
class _EnvelopeRow extends StatelessWidget {
  const _EnvelopeRow({
    required this.icon,
    required this.name,
    required this.left,
    required this.filled,
    required this.color,
  });

  final String icon;
  final String name;
  final String left;
  final double filled;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final choice = envelopeIconChoices[icon]!;
    return Row(
      children: [
        EnvelopeAvatar(
          icon: icon,
          color: choice.suggestedColor,
          size: 32,
          square: true,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    left,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _Bar(value: filled, color: color),
            ],
          ),
        ),
      ],
    );
  }
}

/// Slide 1: a gold coin drops into the envelope; two envelopes fill their
/// bars (R5).
List<Widget> _envelopes(BuildContext context, double t, Currency currency) {
  final l10n = AppLocalizations.of(context);
  final status = Theme.of(context).extension<BudgetColors>()!;
  final drop = _phase(t, 0, 0.55, Curves.bounceOut);
  final rows = _phase(t, 0.3, 0.65);
  final bars = _phase(t, 0.5, 1);
  return [
    Positioned(
      left: 86,
      top: 0,
      child: Container(
        width: 128,
        height: 128,
        decoration: const BoxDecoration(
          color: BrandColors.accent,
          shape: BoxShape.circle,
        ),
        child: CustomPaint(
          painter: EnveloMarkPainter(
            widthFactor: 0.6,
            coinDrop: _lerp(-190, 30, drop),
          ),
        ),
      ),
    ),
    Positioned(
      left: 18,
      right: 18,
      top: 128,
      child: Opacity(
        opacity: rows,
        child: Transform.translate(
          offset: Offset(0, _lerp(24, 0, rows)),
          child: _Card(
            child: Column(
              children: [
                _EnvelopeRow(
                  icon: 'groceries',
                  name: l10n.templateGroceries,
                  left: l10n.leftAmount(_whole(context, 180, currency)),
                  filled: 0.55 * bars,
                  color: status.onTrack,
                ),
                const SizedBox(height: 12),
                _EnvelopeRow(
                  icon: 'outings',
                  name: l10n.templateOutings,
                  left: l10n.leftAmount(_whole(context, 20, currency)),
                  filled: 0.87 * bars,
                  color: status.nearLimit,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  ];
}

/// Slide 2: a calendar turns to the 5th; the rent slides in and its
/// envelope's bar fills (R5).
List<Widget> _recurring(BuildContext context, double t, Currency currency) {
  final l10n = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final status = theme.extension<BudgetColors>()!;
  final locale = Localizations.localeOf(context).toLanguageTag();
  final day = 1 + (_phase(t, 0, 0.45, Curves.easeInOut) * 4).round();
  final row = _phase(t, 0.35, 0.7, Curves.easeOutBack);
  final paid = _phase(t, 0.6, 1);
  final month = DateFormat.MMM(locale).format(DateTime(2027)).toUpperCase();
  return [
    Positioned(
      left: 22,
      top: 18,
      child: _Card(
        padding: 0,
        child: SizedBox(
          width: 96,
          height: 104,
          child: Column(
            children: [
              Container(
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(Radii.row),
                  ),
                ),
                child: Text(
                  month.replaceAll('.', ''),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    '$day',
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    Positioned(
      left: 128,
      top: 36,
      width: 160,
      child: Opacity(
        opacity: row.clamp(0, 1),
        child: Transform.translate(
          offset: Offset(_lerp(60, 0, row), 0),
          child: _Card(
            padding: 10,
            child: Row(
              children: [
                const EnvelopeAvatar(
                  icon: 'home',
                  color: 0xFF3949AB,
                  size: 30,
                  square: true,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.templateRent,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            _whole(context, 800, currency),
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        l10n.everyMonthOn(formatDayOfMonth(context, 5)),
                        maxLines: 2,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    Positioned(
      left: 18,
      right: 18,
      top: 150,
      child: _Card(
        child: _EnvelopeRow(
          icon: 'home',
          name: l10n.templateRent,
          // 850 in the envelope, the 800 of the rent taken on the 5th.
          left: l10n.leftAmount(
            _whole(context, (850 - 800 * paid).round(), currency),
          ),
          filled: paid * 800 / 850,
          color: status.onTrack,
        ),
      ),
    ),
  ];
}

/// Slide 3: a phone draws itself around a lock; the cloud, the account,
/// the ads and the tracking fade out, crossed (R5).
List<Widget> _private(BuildContext context, double t) {
  final colors = Theme.of(context).colorScheme;
  final status = Theme.of(context).extension<BudgetColors>()!;
  final outline = _phase(t, 0, 0.4, Curves.easeInOut);
  final lock = _phase(t, 0.3, 0.6, Curves.easeOutBack);
  Widget away(IconData icon, double from) {
    final cross = _phase(t, from, from + 0.25);
    return Opacity(
      opacity: _lerp(1, 0.75, cross),
      child: CustomPaint(
        foregroundPainter: _StrikePainter(
          progress: cross,
          color: status.overspent,
        ),
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: colors.surfaceContainerHigh,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 26, color: colors.onSurfaceVariant),
        ),
      ),
    );
  }

  return [
    Positioned(
      left: 102,
      top: 26,
      child: CustomPaint(
        size: const Size(96, 176),
        painter: _PhonePainter(
          progress: outline,
          color: colors.onSurface.withValues(alpha: 0.7),
        ),
        child: SizedBox(
          width: 96,
          height: 176,
          child: Center(
            child: Transform.scale(
              scale: lock,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.lock_rounded,
                  size: 30,
                  color: colors.onPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    Positioned(left: 26, top: 34, child: away(Icons.cloud_rounded, 0.45)),
    Positioned(left: 36, top: 136, child: away(Icons.campaign_rounded, 0.55)),
    Positioned(right: 26, top: 44, child: away(Icons.person_rounded, 0.5)),
    Positioned(
      right: 34,
      top: 146,
      child: away(Icons.query_stats_rounded, 0.6),
    ),
  ];
}

/// Slide 4: the mark, an arrow turning that becomes a check mark, and
/// "GPL v3" next to a price of zero (R5).
List<Widget> _updates(BuildContext context, double t, Currency currency) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final status = theme.extension<BudgetColors>()!;
  final tile = _phase(t, 0, 0.35, Curves.easeOutBack);
  final turn = _phase(t, 0.15, 0.6, Curves.easeInOut);
  final done = _phase(t, 0.6, 0.8, Curves.easeOutBack);
  final pills = _phase(t, 0.55, 0.95);
  final badge = Color.lerp(colors.surfaceContainerHigh, status.onTrack, done)!;
  Widget pill(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: ShapeDecoration(
      color: colors.surfaceContainerHigh,
      shape: const StadiumBorder(),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: colors.primary),
        const SizedBox(width: 6),
        Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
  return [
    Positioned(
      left: 94,
      top: 22,
      child: Transform.scale(
        scale: _lerp(0.8, 1, tile),
        child: const CustomPaint(
          size: Size.square(112),
          painter: EnveloTilePainter(),
        ),
      ),
    ),
    Positioned(
      left: 180,
      top: 108,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: badge,
          shape: BoxShape.circle,
          border: Border.all(color: theme.scaffoldBackgroundColor, width: 4),
        ),
        child: done < 0.5
            ? Transform.rotate(
                angle: turn * 3 * math.pi,
                child: Icon(
                  Icons.sync_rounded,
                  size: 22,
                  color: colors.onSurfaceVariant,
                ),
              )
            : Transform.scale(
                scale: done,
                child: Icon(
                  Icons.check_rounded,
                  size: 24,
                  color: theme.brightness == Brightness.dark
                      ? colors.surface
                      : Colors.white,
                ),
              ),
      ),
    ),
    Positioned(
      left: 0,
      right: 0,
      top: 172,
      child: Opacity(
        opacity: pills,
        child: Transform.translate(
          offset: Offset(0, _lerp(16, 0, pills)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              pill(Icons.code_rounded, 'GPL v3'),
              const SizedBox(width: Space.s),
              pill(Icons.favorite_rounded, _whole(context, 0, currency)),
            ],
          ),
        ),
      ),
    ),
  ];
}

/// A phone's outline drawn up to [progress], with its speaker slot.
class _PhonePainter extends CustomPainter {
  const _PhonePainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final body = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(2.5),
          const Radius.circular(20),
        ),
      );
    for (final metric in body.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
    }
    if (progress == 1) {
      canvas.drawLine(
        Offset(size.width / 2 - 12, 14),
        Offset(size.width / 2 + 12, 14),
        paint..strokeWidth = 4,
      );
    }
  }

  @override
  bool shouldRepaint(_PhonePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// A line across a round badge, drawn up to [progress].
class _StrikePainter extends CustomPainter {
  const _StrikePainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress == 0) return;
    final start = Offset(size.width * 0.18, size.height * 0.18);
    final end = Offset(size.width * 0.82, size.height * 0.82);
    canvas.drawLine(
      start,
      Offset.lerp(start, end, progress)!,
      Paint()
        ..color = color
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_StrikePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
