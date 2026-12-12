import 'calendar_date.dart';
import 'effective_schedule.dart';
import 'entities.dart';
import 'money.dart';
import 'period.dart';
import 'recurring.dart';

/// Everything the engine needs to compute a budget. The data layer loads it;
/// the engine never reads storage itself.
final class BudgetData {
  const BudgetData({
    required this.currency,
    required this.periodRule,
    this.envelopes = const [],
    this.allocations = const [],
    this.incomes = const [],
    this.incomeAmounts = const [],
    this.incomeOverrides = const [],
    this.transactions = const [],
    this.recurringRules = const [],
    this.dismissedOccurrenceIds = const {},
  });

  final Currency currency;
  final PeriodRule periodRule;
  final List<Envelope> envelopes;
  final List<Allocation> allocations;
  final List<Income> incomes;
  final List<IncomeAmount> incomeAmounts;
  final List<IncomeOverride> incomeOverrides;

  /// Transactions that exist (not deleted).
  final List<Transaction> transactions;
  final List<RecurringRule> recurringRules;

  /// Ids of posted occurrences the person deleted. They must not be posted
  /// again, nor shown as upcoming.
  final Set<String> dismissedOccurrenceIds;
}

/// How far an envelope is into its budget (ADR 0010, ADR 0014).
enum EnvelopeStatus {
  /// Money left, and less than 80 % of what is free spent by hand; or
  /// exactly nothing left (ADR 0010).
  onTrack,

  /// Money left, and at least 80 % of what is free spent by hand
  /// (ADR 0014). A planned payment never makes an envelope near the limit.
  nearLimit,

  /// Spent and upcoming amounts exceed the allocation.
  overspent,
}

/// One envelope in one period.
///
/// The terms are those of ADR 0014: [planned] payments are the recurring
/// payments of the period, taken ([plannedTaken]) or still to come
/// ([upcoming]); what is [free] is the allocation once they are set aside;
/// what is [spentByHand] is the rest of [spent].
final class EnvelopeSummary {
  EnvelopeSummary({
    required this.envelope,
    required this.allocated,
    required this.spent,
    required this.upcoming,
    Money? plannedTaken,
    bool? hasTransactions,
    bool? hasUpcoming,
  }) : plannedTaken = plannedTaken ?? Money.zero(allocated.currency),
       hasTransactions = hasTransactions ?? !spent.isZero,
       hasUpcoming = hasUpcoming ?? !upcoming.isZero;

  final Envelope envelope;

  /// Allocation in force for the period.
  final Money allocated;

  /// Expenses minus refunds dated in the period.
  final Money spent;

  /// Recurring occurrences of the period not posted yet: the planned
  /// payments still to come.
  final Money upcoming;

  /// The part of [spent] that recurring rules posted (transactions with a
  /// rule link, dated in the period): the planned payments already taken,
  /// with the amounts they have now. Zero when not given.
  final Money plannedTaken;

  /// At least one transaction (an expense or a refund) is dated in the
  /// period, even when they add up to nothing. When not given: [spent] is
  /// not zero.
  final bool hasTransactions;

  /// At least one recurring payment is due in the period and not posted
  /// yet. When not given: [upcoming] is not zero.
  final bool hasUpcoming;

  /// The envelope is used in the period (spec 0017, R16): Misc always;
  /// any other when its allocation is above 0, a transaction is dated in
  /// the period, or a recurring payment is due and not posted yet. Home
  /// shows only these (R17); the others are under "No amount" in
  /// Envelopes (R18). Computed, never stored (ADR 0003).
  bool get isUsed =>
      envelope.isDefault ||
      allocated.isPositive ||
      hasTransactions ||
      hasUpcoming;

  /// The recurring payments of the period, taken or still to come.
  Money get planned => plannedTaken + upcoming;

  /// Expenses minus refunds that no recurring rule posted.
  Money get spentByHand => spent - plannedTaken;

  /// What the envelope has once its planned payments are set aside:
  /// allocated − planned. Zero or negative when they take it all, or more.
  Money get free => allocated - planned;

  /// What can still be spent: allocated − spent − upcoming, or free − spent
  /// by hand. Negative when overspent.
  Money get available => allocated - spent - upcoming;

  /// The envelope as it would be with [spending] more spent by hand: an
  /// expense being typed ([Transaction.spending], negative for a refund), to
  /// show what will be left before it is saved (spec 0004, R15).
  EnvelopeSummary withSpending(Money spending) => EnvelopeSummary(
    envelope: envelope,
    allocated: allocated,
    spent: spent + spending,
    upcoming: upcoming,
    plannedTaken: plannedTaken,
    hasTransactions: hasTransactions || !spending.isZero,
    hasUpcoming: hasUpcoming,
  );

  EnvelopeStatus get status => _statusOf(available, spentByHand, free);

  /// What is left for each day until the end of [period], from [today],
  /// today included, rounded down to the cent (spec 0019, R11). `null` when
  /// [today] is not in [period], when nothing is left or the envelope is
  /// overspent, and when it rounds down to nothing.
  DailyAmount? dailyAmount(BudgetPeriod period, CalendarDate today) {
    if (!period.contains(today) || !available.isPositive) return null;
    final days = period.daysRemaining(today);
    final perDay = available.divideTruncated(days);
    if (!perDay.isPositive) return null;
    return DailyAmount(left: available, days: days, perDay: perDay);
  }
}

/// What is left in an envelope spread over the days left in its period
/// (spec 0019, R11).
final class DailyAmount {
  const DailyAmount({
    required this.left,
    required this.days,
    required this.perDay,
  });

  /// What is left in the envelope.
  final Money left;

  /// The days left in the period, today included: 1 on its last day.
  final int days;

  /// [left] divided by [days], rounded down to the cent. All of [left] on
  /// the last day.
  final Money perDay;
}

/// ADR 0014: overspent when less than nothing is left; on track when exactly
/// nothing is left, as a rent paid in full (ADR 0010); near the limit when
/// what is spent by hand is at least 80 % of what is free (5 × spent by
/// hand ≥ 4 × free, in minor units); on track otherwise.
EnvelopeStatus _statusOf(Money available, Money spentByHand, Money free) {
  if (available.isNegative) return EnvelopeStatus.overspent;
  if (available.isZero) return EnvelopeStatus.onTrack;
  return 5 * spentByHand.minor >= 4 * free.minor
      ? EnvelopeStatus.nearLimit
      : EnvelopeStatus.onTrack;
}

/// The whole budget for one period.
final class PeriodSummary {
  const PeriodSummary({
    required this.period,
    required this.income,
    required this.envelopes,
    required this.currency,
  });

  final BudgetPeriod period;
  final Currency currency;

  /// Income for the period: amounts actually received where entered,
  /// planned amounts otherwise.
  final Money income;

  /// Visible envelopes, in display order: every envelope not archived in
  /// the period, and an archived one with a transaction or a payment due
  /// in it. The totals are worked out on all of them.
  final List<EnvelopeSummary> envelopes;

  /// The [envelopes] used in the period (spec 0017, R16), in display
  /// order: those Home shows (R17). The totals do not change, since an
  /// envelope not used has nothing allocated, spent or upcoming.
  List<EnvelopeSummary> get usedEnvelopes => [
    for (final summary in envelopes)
      if (summary.isUsed) summary,
  ];

  /// The [envelopes] not used in the period and not archived, in display
  /// order: the "No amount" group of Envelopes (spec 0017, R18, R20).
  List<EnvelopeSummary> get unusedEnvelopes => [
    for (final summary in envelopes)
      if (!summary.isUsed && summary.envelope.archivedOn == null) summary,
  ];

  Money get allocated => Money.sum(envelopes.map((e) => e.allocated), currency);
  Money get spent => Money.sum(envelopes.map((e) => e.spent), currency);
  Money get upcoming => Money.sum(envelopes.map((e) => e.upcoming), currency);
  Money get available => allocated - spent - upcoming;

  /// The planned payments taken in all envelopes ([EnvelopeSummary.plannedTaken]).
  Money get plannedTaken =>
      Money.sum(envelopes.map((e) => e.plannedTaken), currency);

  /// What is spent by hand in all envelopes ([EnvelopeSummary.spentByHand]).
  Money get spentByHand => spent - plannedTaken;

  /// What is free in all envelopes ([EnvelopeSummary.free]).
  Money get free => allocated - plannedTaken - upcoming;

  /// Income not given to any envelope ("left to allocate"). Negative when
  /// more is allocated than earned.
  Money get unallocated => income - allocated;

  /// The status of the budget as a whole, by the rule of one envelope on
  /// the totals (ADR 0014): overspent when less than nothing is available
  /// in total, on track when it is used exactly in full, near the limit
  /// when the total spent by hand is at least 80 % of the total free.
  EnvelopeStatus get status => _statusOf(available, spentByHand, free);
}

/// Computes budgets from [BudgetData]. Pure functions, no state.
///
/// Balances are never stored or synced: they are always recomputed from the
/// transactions, so every device that has the same transactions shows the
/// same numbers.
abstract final class BudgetEngine {
  /// The budget for [period], as seen on [today].
  static PeriodSummary summarize(
    BudgetData data,
    BudgetPeriod period, {
    required CalendarDate today,
  }) {
    final currency = data.currency;
    final zero = Money.zero(currency);

    final spentByEnvelope = <String, Money>{};
    final plannedTakenByEnvelope = <String, Money>{};
    final postedIds = <String>{};
    for (final transaction in data.transactions) {
      postedIds.add(transaction.id);
      if (!period.contains(transaction.date)) continue;
      spentByEnvelope.update(
        transaction.envelopeId,
        (spent) => spent + transaction.spending,
        ifAbsent: () => transaction.spending,
      );
      // Posted by a recurring rule: a planned payment taken (ADR 0014), also
      // once edited or moved to another envelope.
      if (transaction.recurringRuleId != null) {
        plannedTakenByEnvelope.update(
          transaction.envelopeId,
          (taken) => taken + transaction.spending,
          ifAbsent: () => transaction.spending,
        );
      }
    }

    final upcomingByEnvelope = <String, Money>{};
    for (final occurrence in _unposted(
      data,
      period.start,
      period.end,
      postedIds,
    )) {
      upcomingByEnvelope.update(
        occurrence.rule.envelopeId,
        (upcoming) => upcoming + occurrence.amount,
        ifAbsent: () => occurrence.amount,
      );
    }

    final allocationsByEnvelope = <String, List<Effective<Money>>>{};
    for (final allocation in data.allocations) {
      (allocationsByEnvelope[allocation.envelopeId] ??= []).add(
        Effective(allocation.from, allocation.amount),
      );
    }

    final visible =
        data.envelopes
            .where(
              (envelope) =>
                  envelope.isVisibleIn(period) ||
                  spentByEnvelope.containsKey(envelope.id) ||
                  upcomingByEnvelope.containsKey(envelope.id),
            )
            .toList()
          ..sort((a, b) {
            final byOrder = a.sortOrder.compareTo(b.sortOrder);
            return byOrder != 0 ? byOrder : a.name.compareTo(b.name);
          });

    final envelopes = [
      for (final envelope in visible)
        EnvelopeSummary(
          envelope: envelope,
          // A change dated anywhere in the period applies to the whole period.
          allocated:
              EffectiveSchedule<Money>(
                allocationsByEnvelope[envelope.id] ?? const [],
              ).valueAt(period.end) ??
              zero,
          spent: spentByEnvelope[envelope.id] ?? zero,
          upcoming: upcomingByEnvelope[envelope.id] ?? zero,
          plannedTaken: plannedTakenByEnvelope[envelope.id] ?? zero,
          hasTransactions: spentByEnvelope.containsKey(envelope.id),
          hasUpcoming: upcomingByEnvelope.containsKey(envelope.id),
        ),
    ];

    return PeriodSummary(
      period: period,
      currency: currency,
      income: _income(data, period),
      envelopes: envelopes,
    );
  }

  /// Recurring occurrences of [period] not posted yet, by due date: what
  /// [EnvelopeSummary.upcoming] adds up.
  static List<RecurringOccurrence> upcomingOccurrences(
    BudgetData data,
    BudgetPeriod period,
  ) {
    final postedIds = {for (final t in data.transactions) t.id};
    return _unposted(data, period.start, period.end, postedIds).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  }

  /// Recurring occurrences due on or before [today] that are not posted yet.
  /// The data layer saves them as transactions, which also catches up on
  /// days the app was not opened.
  static List<Transaction> occurrencesToPost(
    BudgetData data, {
    required CalendarDate today,
  }) {
    final postedIds = {for (final t in data.transactions) t.id};
    final earliestStart = data.recurringRules.isEmpty
        ? today
        : data.recurringRules
              .map((rule) => rule.startDate)
              .reduce((a, b) => a < b ? a : b);
    return [
      for (final occurrence in _unposted(data, earliestStart, today, postedIds))
        occurrence.toTransaction(),
    ]..sort((a, b) => a.date.compareTo(b.date));
  }

  static Iterable<RecurringOccurrence> _unposted(
    BudgetData data,
    CalendarDate from,
    CalendarDate to,
    Set<String> postedIds,
  ) sync* {
    for (final rule in data.recurringRules) {
      for (final occurrence in rule.occurrencesBetween(from, to)) {
        final id = occurrence.transactionId;
        if (!postedIds.contains(id) &&
            !data.dismissedOccurrenceIds.contains(id)) {
          yield occurrence;
        }
      }
    }
  }

  static Money _income(BudgetData data, BudgetPeriod period) {
    final zero = Money.zero(data.currency);
    var total = zero;
    for (final income in data.incomes.where((i) => i.countsIn(period))) {
      final override = data.incomeOverrides
          .where(
            (o) => o.incomeId == income.id && o.periodStart == period.start,
          )
          .lastOrNull;
      final planned = EffectiveSchedule<Money>([
        for (final amount in data.incomeAmounts)
          if (amount.incomeId == income.id)
            Effective(amount.from, amount.amount),
      ]).valueAt(period.end);
      total += override?.amount ?? planned ?? zero;
    }
    return total;
  }
}
