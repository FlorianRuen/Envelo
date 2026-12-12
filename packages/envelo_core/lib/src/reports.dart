import 'budget_engine.dart';
import 'calendar_date.dart';
import 'entities.dart';
import 'money.dart';
import 'period.dart';

/// One envelope in one period of a report (spec 0013).
final class EnvelopePeriodReport {
  const EnvelopePeriodReport({
    required this.envelope,
    required this.spent,
    required this.allocated,
  });

  final Envelope envelope;

  /// Expenses minus refunds of the period, never below zero: a refund
  /// larger than the spending draws no negative bar.
  final Money spent;

  /// Allocation in force for the period.
  final Money allocated;
}

/// An envelope's part of a period's spending (BY ENVELOPE, spec 0013, R6).
final class EnvelopeShare {
  const EnvelopeShare({
    required this.envelope,
    required this.spent,
    required this.allocated,
    required this.percent,
  });

  final Envelope envelope;
  final Money spent;
  final Money allocated;

  /// Share of the period's spending, in whole percent rounded down, from 0
  /// to 100.
  final int percent;

  bool get isOver => spent > allocated;
}

/// One period of a report.
final class PeriodReport {
  const PeriodReport({
    required this.period,
    required this.spent,
    required this.income,
    required this.envelopes,
    required this.isCurrent,
  });

  final BudgetPeriod period;

  /// Expenses minus refunds of the whole period, refunds counted even when
  /// they are larger than an envelope's spending.
  final Money spent;

  /// Income of the period, as on Home.
  final Money income;

  /// Every envelope of the period, in display order.
  final List<EnvelopePeriodReport> envelopes;

  /// The period containing today: its spending is what is spent so far.
  final bool isCurrent;

  bool get isFinished => !isCurrent;

  /// Spending above a positive income. A period with no income is never
  /// over it (spec 0013, Edge cases).
  bool get isOverIncome => income.isPositive && spent > income;

  /// The envelopes that spent something, largest first, with their share of
  /// [spent].
  List<EnvelopeShare> get byEnvelope {
    final total = spent.minor;
    final shares = [
      for (final e in envelopes)
        if (e.spent.isPositive)
          EnvelopeShare(
            envelope: e.envelope,
            spent: e.spent,
            allocated: e.allocated,
            percent: total <= 0
                ? 0
                : (e.spent.minor * 100 ~/ total).clamp(0, 100),
          ),
    ];
    // A stable sort keeps the display order for equal amounts.
    return _stableSort(shares, (a, b) => b.spent.compareTo(a.spent));
  }

  EnvelopePeriodReport? envelope(String id) =>
      envelopes.where((e) => e.envelope.id == id).firstOrNull;
}

/// An envelope's average spending against its allocation (AVERAGES, spec
/// 0013, R7).
final class EnvelopeAverage {
  const EnvelopeAverage({
    required this.envelope,
    required this.average,
    required this.allocated,
  });

  final Envelope envelope;

  /// Average spending over the finished periods of the range, rounded to the
  /// cent, half up.
  final Money average;

  /// Allocation of the current period.
  final Money allocated;

  /// What the average spends beyond the allocation: positive when the
  /// envelope is under-allocated.
  Money get difference => average - allocated;
}

/// One bar of an envelope's chart (spec 0013, R9).
final class EnvelopePeriodPoint {
  const EnvelopePeriodPoint({
    required this.period,
    required this.spent,
    required this.allocated,
    required this.isCurrent,
  });

  final BudgetPeriod period;

  /// Never below zero.
  final Money spent;
  final Money allocated;
  final bool isCurrent;
}

/// Spending, income and allocations over the last periods, for the Reports
/// screen and an envelope's chart (spec 0013). Computed from [BudgetData] by
/// [BudgetEngine.summarize]; nothing of it is stored.
final class BudgetHistory {
  const BudgetHistory._(this.periods, this.currency, this._envelopeFirst);

  /// The last [count] periods ending with the one containing [today], oldest
  /// first. Periods before the budget's first period are left out, so a
  /// budget started 3 periods ago has 3 periods, and the current period is
  /// always there.
  factory BudgetHistory.of(
    BudgetData data, {
    required CalendarDate today,
    required int count,
  }) {
    if (count < 1) throw ArgumentError.value(count, 'count', 'must be >= 1');
    final rule = data.periodRule;
    final current = rule.periodContaining(today);
    final first = firstPeriodStart(data);
    final periods = <BudgetPeriod>[current];
    while (periods.length < count) {
      final previous = rule.previous(periods.first);
      if (first == null || previous.end < first) break;
      periods.insert(0, previous);
    }
    final envelopeFirst = <String, CalendarDate>{};
    for (final a in data.allocations) {
      final known = envelopeFirst[a.envelopeId];
      if (known == null || a.from < known) envelopeFirst[a.envelopeId] = a.from;
    }
    return BudgetHistory._(
      [
        for (final period in periods)
          _report(data, period, today: today, isCurrent: period == current),
      ],
      data.currency,
      envelopeFirst,
    );
  }

  /// Oldest first; the last one is the current period.
  final List<PeriodReport> periods;
  final Currency currency;

  /// Each envelope's earliest allocation date.
  final Map<String, CalendarDate> _envelopeFirst;

  PeriodReport get current => periods.last;

  /// The periods of the range that are over.
  List<PeriodReport> get finished => [
    for (final p in periods)
      if (p.isFinished) p,
  ];

  /// Average spending of the finished periods; `null` when there is none.
  Money? get averageSpent => _average([for (final p in finished) p.spent]);

  /// Average income of the finished periods; `null` when there is none.
  Money? get averageIncome => _average([for (final p in finished) p.income]);

  /// The largest spending or income of the range, for the chart's scale.
  Money get largest => periods
      .expand((p) => [p.spent, p.income])
      .fold(Money.zero(currency), (a, b) => b > a ? b : a);

  /// For each envelope not archived, its average spending over the finished
  /// periods since its first period, against its current allocation; the
  /// most under-allocated first. Empty when no period is finished.
  List<EnvelopeAverage> get averages {
    final done = finished;
    if (done.isEmpty) return const [];
    final zero = Money.zero(currency);
    final averages = <EnvelopeAverage>[];
    for (final e in current.envelopes) {
      if (e.envelope.archivedOn != null) continue;
      final since = _firstIndex(e.envelope.id);
      final spent = [
        for (final p in periods.sublist(since))
          if (p.isFinished) p.envelope(e.envelope.id)?.spent ?? zero,
      ];
      final average = _average(spent);
      if (average == null) continue;
      averages.add(
        EnvelopeAverage(
          envelope: e.envelope,
          average: average,
          allocated: e.allocated,
        ),
      );
    }
    return _stableSort(
      averages,
      (a, b) => b.difference.compareTo(a.difference),
    );
  }

  /// The bars of the envelope [envelopeId]: one per period of the range from
  /// its first period, oldest first. Only the current period when it has no
  /// past in the range.
  List<EnvelopePeriodPoint> envelope(String envelopeId) {
    final zero = Money.zero(currency);
    return [
      for (final p in periods.sublist(_firstIndex(envelopeId)))
        EnvelopePeriodPoint(
          period: p.period,
          spent: p.envelope(envelopeId)?.spent ?? zero,
          allocated: p.envelope(envelopeId)?.allocated ?? zero,
          isCurrent: p.isCurrent,
        ),
    ];
  }

  /// The index in [periods] of [envelopeId]'s first period: the first one
  /// with an allocation dated in or before it, or where it spent something
  /// (spec 0013, Edge cases: an envelope created mid-range starts at its
  /// first period). The current period when there is none.
  int _firstIndex(String envelopeId) {
    final first = _envelopeFirst[envelopeId];
    final index = periods.indexWhere(
      (p) =>
          (first != null && first <= p.period.end) ||
          (p.envelope(envelopeId)?.spent.isPositive ?? false),
    );
    return index < 0 ? periods.length - 1 : index;
  }

  /// The start of the budget's first period: the earliest allocation or
  /// income amount, both dated from it when the budget is set up. `null`
  /// when there is neither.
  static CalendarDate? firstPeriodStart(BudgetData data) {
    final dates = [
      for (final a in data.allocations) a.from,
      for (final i in data.incomeAmounts) i.from,
    ];
    if (dates.isEmpty) return null;
    return dates.reduce((a, b) => a < b ? a : b);
  }

  static PeriodReport _report(
    BudgetData data,
    BudgetPeriod period, {
    required CalendarDate today,
    required bool isCurrent,
  }) {
    final summary = BudgetEngine.summarize(data, period, today: today);
    final zero = Money.zero(data.currency);
    return PeriodReport(
      period: period,
      spent: summary.spent,
      income: summary.income,
      isCurrent: isCurrent,
      envelopes: [
        for (final e in summary.envelopes)
          EnvelopePeriodReport(
            envelope: e.envelope,
            spent: e.spent.isNegative ? zero : e.spent,
            allocated: e.allocated,
          ),
      ],
    );
  }

  /// The average of [amounts] rounded to the cent, half up; `null` for none.
  Money? _average(List<Money> amounts) {
    if (amounts.isEmpty) return null;
    final total = Money.sum(amounts, currency).minor;
    final n = amounts.length;
    // floor((2 × total + n) / 2n) is total / n rounded half up.
    final numerator = 2 * total + n;
    final denominator = 2 * n;
    final floor = numerator >= 0
        ? numerator ~/ denominator
        : -((-numerator + denominator - 1) ~/ denominator);
    return Money(floor, currency);
  }
}

List<T> _stableSort<T>(List<T> items, int Function(T a, T b) compare) {
  final indexed = [for (var i = 0; i < items.length; i++) (i, items[i])];
  indexed.sort((a, b) {
    final byValue = compare(a.$2, b.$2);
    return byValue != 0 ? byValue : a.$1.compareTo(b.$1);
  });
  return [for (final (_, item) in indexed) item];
}
