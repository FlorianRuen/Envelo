import 'package:envelo_core/envelo_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../formatting/date_format.dart';
import '../../routing/router.dart';
import '../../settings/app_settings.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/eyebrow.dart';
import '../../widgets/fitted_label.dart';
import '../../widgets/money.dart';
import '../../widgets/period_bar_chart.dart';
import '../../widgets/round_icon_button.dart';

/// How many periods Reports shows: 6 or 12 (spec 0013, R3). A device
/// preference, not synced.
final reportsRangeProvider = NotifierProvider<ReportsRangeController, int>(
  ReportsRangeController.new,
);

class ReportsRangeController extends Notifier<int> {
  static const _key = 'reports.periods';
  static const choices = [6, 12];

  @override
  int build() {
    final stored = ref.read(sharedPreferencesProvider).getInt(_key);
    return choices.contains(stored) ? stored! : choices.first;
  }

  Future<void> set(int periods) async {
    state = periods;
    await ref.read(sharedPreferencesProvider).setInt(_key, periods);
  }
}

/// Bars of [points] for a [PeriodBarChart] of one envelope, its allocation
/// as the line (spec 0013, R9, R11).
List<ChartBar> envelopeChartBars(
  BuildContext context,
  List<EnvelopePeriodPoint> points, {
  required CalendarDate today,
}) {
  final l10n = AppLocalizations.of(context);
  return [
    for (final p in points)
      ChartBar(
        value: p.spent,
        line: p.allocated,
        isCurrent: p.isCurrent,
        label: formatPeriodShort(context, p.period),
        semanticsLabel: l10n.reportsEnvelopeBarLabel(
          formatPeriodTitle(context, p.period, today: today),
          money(context, p.spent),
          money(context, p.allocated),
        ),
      ),
  ];
}

/// The label of a whole chart for screen readers: its title, then each
/// bar's label (R11).
String chartSemanticsLabel(BuildContext context, List<ChartBar> bars) =>
    AppLocalizations.of(context)
        .reportsChartLabel(bars.map((b) => b.semanticsLabel).join('. '));

/// Reports (spec 0013, R3 to R8): spending per period against the income,
/// where the money went in a period, and each envelope's average against
/// its allocation.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  /// The selected period; the current one when `null` (R5).
  BudgetPeriod? _selected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    if (snapshot == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final today = ref.watch(todayProvider);
    final range = ref.watch(reportsRangeProvider);
    final history = BudgetHistory.of(snapshot.data, today: today, count: range);
    final periods = history.periods;
    final selectedIndex = periods.indexWhere((p) => p.period == _selected);
    final selected = selectedIndex < 0 ? periods.length - 1 : selectedIndex;
    final report = periods[selected];
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    Widget group(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(Space.xs, Space.xl, 0, Space.m - 2),
      child: Semantics(header: true, child: Eyebrow(title)),
    );

    final title = Semantics(
      header: true,
      child: FittedLabel(
        l10n.reportsTitle,
        style: theme.textTheme.headlineLarge,
        alignment: AlignmentDirectional.centerStart,
      ),
    );
    final capsule = SegmentedButton<int>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(value: 6, label: FittedLabel(l10n.reportsSixPeriods)),
        ButtonSegment(value: 12, label: FittedLabel(l10n.reportsTwelvePeriods)),
      ],
      selected: {range},
      onSelectionChanged: (selection) =>
          ref.read(reportsRangeProvider.notifier).set(selection.single),
    );

    final shares = report.byEnvelope;
    final averages = history.averages;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.s,
            Space.screen,
            Space.xl,
          ),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: RoundIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () =>
                    context.canPop() ? context.pop() : context.go(Routes.home),
              ),
            ),
            const SizedBox(height: Space.m),
            // At a large text size, the capsule goes under the title rather
            // than squeezing it (spec 0002, R22).
            if (large) ...[
              title,
              const SizedBox(height: Space.m),
              SizedBox(width: double.infinity, child: capsule),
            ] else
              Row(
                children: [
                  Expanded(child: title),
                  const SizedBox(width: Space.s),
                  capsule,
                ],
              ),
            if (periods.length == 1)
              Padding(
                padding: const EdgeInsets.only(top: Space.xl),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      l10n.reportsNotYet,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              )
            else ...[
              group(l10n.reportsSpentPerPeriod),
              _SpentTile(
                history: history,
                selected: selected,
                today: today,
                onSelected: (i) =>
                    setState(() => _selected = periods[i].period),
              ),
            ],
            if (shares.isNotEmpty) ...[
              group(l10n.reportsByEnvelope),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.s),
                  child: Column(
                    children: [
                      for (final share in shares)
                        _ShareRow(
                          share: share,
                          large: large,
                          onTap: () => _openEnvelope(
                            share.envelope,
                            report.period,
                            current: history.current.period,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            if (averages.isNotEmpty) ...[
              group(l10n.reportsAverages),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.s),
                  child: Column(
                    children: [
                      for (final average in averages)
                        _AverageRow(average: average),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// An envelope's screen on [period] (R6). Its screen follows the period of
  /// Home; an archived envelope's is given with the route.
  void _openEnvelope(
    Envelope envelope,
    BudgetPeriod period, {
    required BudgetPeriod current,
  }) {
    ref
        .read(selectedPeriodStartProvider.notifier)
        .show(period, current: current);
    context.push(Routes.envelope(envelope.id, period: period.start));
  }
}

/// SPENT PER PERIOD (R4): the averages, then the bars against the income.
class _SpentTile extends StatelessWidget {
  const _SpentTile({
    required this.history,
    required this.selected,
    required this.today,
    required this.onSelected,
  });

  final BudgetHistory history;
  final int selected;
  final CalendarDate today;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final averageSpent = history.averageSpent;
    final averageIncome = history.averageIncome;
    final bars = [
      for (final p in history.periods)
        ChartBar(
          value: p.spent.isNegative ? Money.zero(p.spent.currency) : p.spent,
          line: p.income,
          isCurrent: p.isCurrent,
          label: formatPeriodShort(context, p.period),
          semanticsLabel:
              (p.isCurrent
              ? l10n.reportsBarLabelCurrent
              : l10n.reportsBarLabel)(
                formatPeriodTitle(context, p.period, today: today),
                money(context, p.spent),
                money(context, p.income),
              ),
        ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (averageSpent != null)
              Text(
                l10n.reportsAverageSpent(money(context, averageSpent)),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            if (averageIncome != null)
              Text(
                l10n.reportsAverageIncome(money(context, averageIncome)),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(height: Space.m),
            PeriodBarChart(
              bars: bars,
              selected: selected,
              onSelected: onSelected,
              semanticsLabel: chartSemanticsLabel(context, bars),
            ),
          ],
        ),
      ),
    );
  }
}

/// An envelope in BY ENVELOPE (R6): icon, name, a bar of its share, the
/// amount and the share, its allocation under the bar.
class _ShareRow extends StatelessWidget {
  const _ShareRow({
    required this.share,
    required this.large,
    required this.onTap,
  });

  final EnvelopeShare share;
  final bool large;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final overspent = theme.extension<BudgetColors>()!.overspent;
    final tint = envelopeColor(context, share.envelope.color);
    final name = Text(
      share.envelope.name,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    );
    final amount = Text(
      l10n.reportsShare(money(context, share.spent), share.percent),
      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
    );
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.l,
          vertical: Space.s + 2,
        ),
        child: Row(
          children: [
            EnvelopeAvatar.of(share.envelope, size: 36, square: true),
            const SizedBox(width: Space.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (large) ...[
                    name,
                    amount,
                  ] else
                    Row(
                      children: [
                        Expanded(child: name),
                        const SizedBox(width: Space.s),
                        amount,
                      ],
                    ),
                  const SizedBox(height: Space.xs + 2),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      height: 6,
                      width: double.infinity,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: ColoredBox(
                              color: theme.colorScheme.surfaceContainerHigh,
                            ),
                          ),
                          FractionallySizedBox(
                            widthFactor: share.percent / 100,
                            heightFactor: 1,
                            child: ColoredBox(color: tint),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    l10n.reportsOfAllocation(money(context, share.allocated)),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: share.isOver
                          ? overspent
                          : theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// An envelope in AVERAGES (R7): its average and its allocation, and the
/// difference in the overspent colour when it spends more on average.
class _AverageRow extends StatelessWidget {
  const _AverageRow({required this.average});

  final EnvelopeAverage average;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final overspent = theme.extension<BudgetColors>()!.overspent;
    final over = average.difference.isPositive;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.l,
        vertical: Space.s + 2,
      ),
      child: Row(
        children: [
          EnvelopeAvatar.of(average.envelope, size: 36, square: true),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  average.envelope.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  l10n.reportsAverageRow(
                    money(context, average.average),
                    money(context, average.allocated),
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (over) ...[
            const SizedBox(width: Space.s),
            Text(
              l10n.reportsOverBy(money(context, average.difference)),
              style: theme.textTheme.titleSmall?.copyWith(
                color: overspent,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
