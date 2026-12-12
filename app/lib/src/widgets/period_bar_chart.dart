import 'dart:math' as math;

import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';

import '../formatting/money_format.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// One bar of a [PeriodBarChart]: one period.
@immutable
class ChartBar {
  const ChartBar({
    required this.value,
    required this.label,
    required this.semanticsLabel,
    this.line,
    this.isCurrent = false,
  });

  /// The bar's height: what was spent. Never negative.
  final Money value;

  /// Where the period's line is drawn: the income, or an envelope's
  /// allocation. No line when `null` or zero (spec 0013, Edge cases).
  final Money? line;

  /// Under the bar: "Dec", "25 Nov".
  final String label;

  /// What a screen reader says for the bar (R11).
  final String semanticsLabel;

  /// The current period, not finished: drawn lighter (R4).
  final bool isCurrent;

  bool get hasLine => line != null && line!.isPositive;

  /// Above its line: in the overspent colour (R4).
  bool get isOver => hasLine && value > line!;
}

/// Spending per period as vertical bars, oldest on the left, each with a
/// horizontal line for its income or allocation (spec 0013, R4, R9, R10).
/// Tapping a bar calls [onSelected]; the [selected] bar is outlined.
///
/// Drawn by Envelo with a [CustomPainter], no chart package. For screen
/// readers the chart is one element labelled [semanticsLabel], and each bar
/// is a button with its own label (R11).
class PeriodBarChart extends StatelessWidget {
  const PeriodBarChart({
    required this.bars,
    required this.selected,
    required this.onSelected,
    required this.semanticsLabel,
    this.height = 140,
    super.key,
  });

  final List<ChartBar> bars;

  /// Index in [bars] of the outlined bar; none when `null`.
  final int? selected;
  final ValueChanged<int> onSelected;
  final String semanticsLabel;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final budget = theme.extension<BudgetColors>()!;
    final muted = theme.textTheme.labelSmall?.copyWith(
      color: colors.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );
    final currency = bars.first.value.currency;
    // The scale fits the largest bar or line (spec 0013, Edge cases).
    final largest = bars
        .expand((b) => [b.value, if (b.hasLine) b.line!])
        .fold(Money.zero(currency), (a, b) => b > a ? b : a);
    final scale = math.max(largest.minor, 1).toDouble();
    // At a large text size, every second label (R12).
    final everySecond = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final last = bars.length - 1;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticsLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Text(
              formatMoneyCompact(
                largest,
                Localizations.localeOf(context).toLanguageTag(),
              ),
              textAlign: TextAlign.end,
              style: muted,
            ),
          ),
          const SizedBox(height: Space.xs),
          SizedBox(
            height: height,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: PeriodBarsPainter(
                      values: [for (final b in bars) b.value.minor / scale],
                      lines: [
                        for (final b in bars)
                          b.hasLine ? b.line!.minor / scale : null,
                      ],
                      colors: [
                        for (final b in bars)
                          b.isCurrent
                              ? _lighter(
                                  b.isOver ? budget.overspent : colors.primary,
                                  colors.surfaceContainerLow,
                                )
                              : b.isOver
                              ? budget.overspent
                              : colors.primary,
                      ],
                      selected: selected,
                      lineColor: colors.onSurface,
                      outlineColor: colors.onSurface,
                      gridColor: colors.outlineVariant,
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < bars.length; i++)
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: i == selected,
                          label: bars[i].semanticsLabel,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onSelected(i),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.s - 2),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < bars.length; i++)
                  Expanded(
                    child: everySecond && (last - i).isOdd
                        ? const SizedBox.shrink()
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              bars[i].label,
                              maxLines: 1,
                              style: muted?.copyWith(
                                color: i == selected ? colors.onSurface : null,
                                fontWeight: i == selected
                                    ? FontWeight.w800
                                    : null,
                              ),
                            ),
                          ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// [color] mixed with the tile's [background]: the bar of a period that
  /// is not finished.
  static Color _lighter(Color color, Color background) =>
      Color.lerp(color, background, 0.5)!;
}

/// Paints the bars and lines of a [PeriodBarChart]. Values are fractions
/// of the chart's height.
class PeriodBarsPainter extends CustomPainter {
  PeriodBarsPainter({
    required this.values,
    required this.lines,
    required this.colors,
    required this.selected,
    required this.lineColor,
    required this.outlineColor,
    required this.gridColor,
  });

  final List<double> values;
  final List<double?> lines;
  final List<Color> colors;
  final int? selected;
  final Color lineColor;
  final Color outlineColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final n = values.length;
    if (n == 0) return;
    // Room above the tallest bar for the selection outline.
    const top = 4.0;
    final height = size.height - top;
    final slot = size.width / n;
    final barWidth = math.min(slot * 0.56, 32.0);
    final radius = Radius.circular(math.min(6, barWidth / 2));

    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    canvas
      ..drawLine(const Offset(0, top), Offset(size.width, top), grid)
      ..drawLine(
        Offset(0, size.height - 0.5),
        Offset(size.width, size.height - 0.5),
        grid,
      );

    for (var i = 0; i < n; i++) {
      final center = slot * (i + 0.5);
      final value = values[i].clamp(0.0, 1.0);
      // A bar with a little spending stays visible.
      final barHeight = value == 0 ? 0.0 : math.max(value * height, 3.0);
      final bar = RRect.fromRectAndCorners(
        Rect.fromLTRB(
          center - barWidth / 2,
          size.height - barHeight,
          center + barWidth / 2,
          size.height,
        ),
        topLeft: radius,
        topRight: radius,
      );
      if (barHeight > 0) canvas.drawRRect(bar, Paint()..color = colors[i]);
      if (i == selected) {
        final outline = RRect.fromRectAndCorners(
          Rect.fromLTRB(
            bar.left - 3,
            math.min(bar.top, size.height - 4) - 3,
            bar.right + 3,
            size.height,
          ),
          topLeft: radius,
          topRight: radius,
        );
        canvas.drawRRect(
          outline,
          Paint()
            ..color = outlineColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }

    final line = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < n; i++) {
      final level = lines[i];
      if (level == null) continue;
      final y = size.height - level.clamp(0.0, 1.0) * height;
      final center = slot * (i + 0.5);
      final half = math.min(slot * 0.42, barWidth / 2 + 8);
      canvas.drawLine(Offset(center - half, y), Offset(center + half, y), line);
    }
  }

  @override
  bool shouldRepaint(PeriodBarsPainter old) =>
      !_listEquals(old.values, values) ||
      !_listEquals(old.lines, lines) ||
      !_listEquals(old.colors, colors) ||
      old.selected != selected ||
      old.lineColor != lineColor ||
      old.outlineColor != outlineColor ||
      old.gridColor != gridColor;

  static bool _listEquals<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
