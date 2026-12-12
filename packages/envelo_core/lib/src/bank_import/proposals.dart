import '../calendar_date.dart';
import '../effective_schedule.dart';
import '../entities.dart';
import '../money.dart';
import '../period.dart';
import '../recurring.dart';
import 'analysis.dart';
import 'payee.dart';

/// The days the files cover: from the first to the last line, or from the
/// OFX `DTSTART` to `DTEND` when they say so (R21).
final class ImportRange {
  ImportRange(this.start, this.end) {
    if (end < start) throw ArgumentError('$end is before $start');
  }

  /// The range of [lines] and of the statement bounds given, when any.
  /// Null when there is no line.
  static ImportRange? of(
    Iterable<CalendarDate> dates, {
    Iterable<CalendarDate> bounds = const [],
  }) {
    final all = [...dates, ...bounds];
    if (all.isEmpty) return null;
    all.sort();
    return ImportRange(all.first, all.last);
  }

  final CalendarDate start;
  final CalendarDate end;

  int get days => start.daysUntil(end) + 1;

  /// The budget periods the range covers whole, give or take 3 days (R21).
  List<BudgetPeriod> coveredPeriods(PeriodRule rule) {
    final periods = <BudgetPeriod>[];
    for (
      var period = rule.periodContaining(start);
      period.start <= end;
      period = rule.next(period)
    ) {
      if (start <= period.start.addDays(3) && end >= period.end.addDays(-3)) {
        periods.add(period);
      }
    }
    return periods;
  }

  /// The days the envelopes are sized from (spec 0010, R1): the last
  /// covered period, or, when none is, the last 30 days of the range (all
  /// of it when shorter).
  SizingPeriod sizingPeriod(PeriodRule rule) {
    final covered = coveredPeriods(rule);
    if (covered.isNotEmpty) return SizingPeriod.of(covered.last);
    final last30 = end.addDays(-29);
    return SizingPeriod.estimated(last30 > start ? last30 : start, end);
  }
}

/// The days whose lines size the envelopes (spec 0010, R1): a budget
/// period the files cover, or the last days of the files when they cover
/// none. Lines outside it are not placed in the review, but still find
/// the recurring payments and the salaries (R2).
final class SizingPeriod {
  SizingPeriod.of(BudgetPeriod this.period)
    : start = period.start,
      end = period.end;

  SizingPeriod.estimated(this.start, this.end) : period = null {
    if (end < start) throw ArgumentError('$end is before $start');
  }

  /// The covered period; null when the amounts are estimated.
  final BudgetPeriod? period;
  final CalendarDate start;
  final CalendarDate end;

  bool get isEstimated => period == null;

  /// Its days: those of the period, or those the estimate is made from.
  int get days => start.daysUntil(end) + 1;

  bool contains(CalendarDate date) => start <= date && date <= end;

  @override
  bool operator ==(Object other) =>
      other is SizingPeriod &&
      other.start == start &&
      other.end == end &&
      other.isEstimated == isEstimated;

  @override
  int get hashCode => Object.hash(start, end, isEstimated);
}

/// How a proposed amount was worked out (R21, R23).
final class AmountBasis {
  const AmountBasis({
    required this.entries,
    required this.total,
    required this.periods,
    required this.estimatedFromDays,
  });

  /// The lines that make it up, newest first.
  final List<ImportEntry> entries;

  /// Their sum: spending for an envelope, credits for an income.
  final Money total;

  /// The covered periods averaged (1 for an envelope, sized from one
  /// period, spec 0010, R1); 0 when the amount is estimated.
  final int periods;

  /// When no period is covered, the days of the range the total was
  /// brought to one period from ("estimated from 21 days"); null otherwise.
  final int? estimatedFromDays;

  bool get isEstimated => estimatedFromDays != null;
}

/// The lines of [entries] that count, and the total brought to one period:
/// the average over the covered periods, or the total of the range × the
/// days of [current] ÷ the days of the range (R21, R28). Returns the
/// basis and that amount in minor units, as a fraction (numerator,
/// denominator) so that callers round it their way.
(AmountBasis, int, int) _perPeriod(
  List<ImportEntry> entries,
  Money Function(ImportEntry) value, {
  required ImportRange range,
  required PeriodRule rule,
  required BudgetPeriod current,
  required Currency currency,
}) {
  final covered = range.coveredPeriods(rule);
  final used = covered.isEmpty
      ? [...entries]
      : [
          for (final entry in entries)
            if (covered.any((p) => p.contains(entry.line.date))) entry,
        ];
  used.sort((a, b) => b.line.date.compareTo(a.line.date));
  final total = Money.sum(used.map(value), currency);
  final basis = AmountBasis(
    entries: used,
    total: total,
    periods: covered.length,
    estimatedFromDays: covered.isEmpty ? range.days : null,
  );
  if (covered.isEmpty) {
    return (basis, total.minor * current.lengthInDays, range.days);
  }
  return (basis, total.minor, covered.length);
}

/// An envelope's proposed amount (R21 to R24).
final class EnvelopeProposal {
  const EnvelopeProposal({
    required this.envelopeId,
    required this.basis,
    required this.proposed,
    this.current,
  });

  final String envelopeId;
  final AmountBasis basis;

  /// Rounded up to a multiple of 10 (R22); null when the spending is zero
  /// or less: nothing is proposed. 0 when no line counts and the envelope
  /// has no allocation yet (spec 0016, R25).
  final Money? proposed;

  /// The envelope's allocation in the current period, on an existing
  /// budget (R24).
  final Money? current;

  /// Its lines in the sizing period are all left out (spec 0016, R25): "No
  /// line counted" on an existing envelope, 0 proposed for another.
  bool get noLineCounted => basis.entries.isEmpty;

  /// Ticked by default: something is proposed and, on an existing budget,
  /// it differs from the current allocation by 10 or more (R24).
  bool get ticked {
    final amount = proposed;
    if (amount == null) return false;
    final now = current;
    if (now == null) return true;
    final step = 10 * amount.currency.minorPerMajor;
    return (amount.minor - now.minor).abs() >= step;
  }
}

/// One proposal per envelope that has lines in the sizing period (spec
/// 0010, R1, R2), in the order of the envelopes' first line.
/// [currentAllocations] gives an existing budget's allocation per envelope
/// in [current].
///
/// An envelope whose lines are all left out is still listed (spec 0016,
/// R25): an existing one proposes nothing ([EnvelopeProposal.noLineCounted]),
/// any other (one the import creates, a template of the quick start) is
/// proposed at 0.
///
/// [recurringEnvelopeIds] are the envelopes the ticked recurring payments
/// go to: an envelope the import creates among them is used even with no
/// line in the sizing period, and listed at 0 with no line counted, after
/// the others (spec 0017, R6, case 2; R7). The listed envelopes the import
/// creates are the ones it uses, and creates (R8).
List<EnvelopeProposal> envelopeProposals(
  List<ImportEntry> entries, {
  required ImportRange range,
  required PeriodRule rule,
  required BudgetPeriod current,
  required Currency currency,
  Map<String, Money> currentAllocations = const {},
  Iterable<String?> recurringEnvelopeIds = const [],
}) {
  final sizing = range.sizingPeriod(rule);
  final byEnvelope = <String, List<ImportEntry>>{};
  for (final entry in entries) {
    final id = entry.envelopeId;
    if (id == null || !entry.isPlaceable || !sizing.contains(entry.line.date)) {
      continue;
    }
    (byEnvelope[id] ??= []).add(entry);
  }
  for (final id in recurringEnvelopeIds) {
    if (isNewImportEnvelope(id)) byEnvelope.putIfAbsent(id!, () => []);
  }
  return [
    for (final MapEntry(key: id, value: lines) in byEnvelope.entries)
      _envelopeProposal(
        id,
        [
          for (final line in lines)
            if (line.counts) line,
        ],
        sizing: sizing,
        current: current,
        currency: currency,
        allocation: currentAllocations[id],
      ),
  ];
}

/// The spending of [lines], all in [sizing], brought to one period: as it
/// is for a covered period, × the days of [current] ÷ the days of
/// [sizing] for an estimate (spec 0010, R1). With no line, 0 is proposed
/// when there is no [allocation], nothing otherwise (spec 0016, R25).
EnvelopeProposal _envelopeProposal(
  String id,
  List<ImportEntry> lines, {
  required SizingPeriod sizing,
  required BudgetPeriod current,
  required Currency currency,
  Money? allocation,
}) {
  final used = [...lines]..sort((a, b) => b.line.date.compareTo(a.line.date));
  final total = Money.sum(used.map((e) => e.spending), currency);
  final basis = AmountBasis(
    entries: used,
    total: total,
    periods: sizing.isEstimated ? 0 : 1,
    estimatedFromDays: sizing.isEstimated ? sizing.days : null,
  );
  if (used.isEmpty) {
    return EnvelopeProposal(
      envelopeId: id,
      basis: basis,
      proposed: allocation == null ? Money.zero(currency) : null,
      current: allocation,
    );
  }
  final (numerator, denominator) = sizing.isEstimated
      ? (total.minor * current.lengthInDays, sizing.days)
      : (total.minor, 1);
  return EnvelopeProposal(
    envelopeId: id,
    basis: basis,
    proposed: roundUpToTen(numerator, denominator, currency),
    current: allocation,
  );
}

/// [numerator] ÷ [denominator] minor units, rounded up to a multiple of 10
/// of the currency (R22): 200.15 € is 210 €, 780 € stays 780 €. Null when
/// zero or less.
Money? roundUpToTen(int numerator, int denominator, Currency currency) {
  if (numerator <= 0) return null;
  final step = 10 * currency.minorPerMajor * denominator;
  final steps = (numerator + step - 1) ~/ step;
  return Money(steps * 10 * currency.minorPerMajor, currency);
}

/// [numerator] ÷ [denominator] minor units, to the nearest minor unit,
/// halves up.
Money _rounded(int numerator, int denominator, Currency currency) =>
    Money((2 * numerator + denominator) ~/ (2 * denominator), currency);

/// A recurring payment found in the files (R25, R27).
final class RecurringCandidate {
  const RecurringCandidate({
    required this.payee,
    required this.payeeKey,
    required this.entries,
    required this.monthly,
    this.yearly = false,
    this.subscriptionByWords = false,
  });

  final String payee;
  final String payeeKey;

  /// Its lines, oldest first.
  final List<ImportEntry> entries;

  /// Found from lines every month; false when found from the words of one
  /// line (a direct debit, a loan, bank fees, a subscription), or yearly.
  final bool monthly;

  /// A yearly payment seen once (spec 0016, R30): its single line looks
  /// yearly.
  final bool yearly;

  /// Its key or label's words hold a keyword of Subscriptions (spec 0016,
  /// R8, R13).
  final bool subscriptionByWords;

  ImportEntry get latest => entries.last;

  /// Found from the words of a line, neither every month nor yearly: the
  /// review gives a hint under it (spec 0016, R9).
  bool get foundFromOneLine => !monthly && !yearly;

  /// Created as a subscription (spec 0016, R8, which replaces spec 0011,
  /// R10) when its key or label's words hold a Subscriptions keyword, or
  /// when its envelope has one of the [subscriptionEnvelopeIcons]; never
  /// when its envelope has one of the [contractEnvelopeIcons].
  bool isSubscriptionIn(String? envelopeIcon) {
    if (contractEnvelopeIcons.contains(envelopeIcon)) return false;
    return subscriptionByWords ||
        subscriptionEnvelopeIcons.contains(envelopeIcon);
  }

  /// The kind of the recurring payment it creates (spec 0018, R26): a
  /// subscription as [isSubscriptionIn] says, a direct debit otherwise;
  /// never an instalment plan.
  RecurringKind kindIn(String? envelopeIcon) => isSubscriptionIn(envelopeIcon)
      ? RecurringKind.subscription
      : RecurringKind.directDebit;

  RecurrenceFrequency get frequency =>
      yearly ? RecurrenceFrequency.yearly : RecurrenceFrequency.monthly;

  /// The latest line's amount, positive.
  Money get amount => latest.spending;

  int get dayOfMonth => latest.line.date.day;

  /// For a yearly one, the latest line's month (spec 0016, R32).
  int? get monthOfYear => yearly ? latest.line.date.month : null;

  String? get envelopeId => latest.envelopeId;

  /// In Misc until the person chooses its envelope (spec 0017, R9, case 2):
  /// its Recurring row says "Envelope to choose" (R10).
  bool get envelopeToChoose => latest.source == PlacementSource.miscForNow;
}

/// The icons of the envelopes whose recurring payments an import creates as
/// subscriptions (spec 0016, R8).
const subscriptionEnvelopeIcons = {'subscriptions', 'internet', 'phone'};

/// The icons of the envelopes whose recurring payments an import never
/// creates as subscriptions: insurance, loans, taxes, bank fees (spec 0016,
/// R8).
const contractEnvelopeIcons = {'insurance', 'loans', 'taxes', 'bankFees'};

/// What the import proposes for a recurring payment (R26, R27).
sealed class RecurringProposal {
  const RecurringProposal(this.candidate);

  final RecurringCandidate candidate;

  /// Ticked by default.
  bool get ticked;
}

/// A new recurring operation (R27).
final class NewRecurringProposal extends RecurringProposal {
  const NewRecurringProposal(super.candidate, {required this.startDate});

  /// Its next due date after today: nothing is posted for the past.
  final CalendarDate startDate;

  /// Ticked when found from two lines or more: a yearly payment seen once
  /// is unticked (spec 0016, R32).
  @override
  bool get ticked => candidate.entries.length >= 2;
}

/// A new price for an existing recurring operation (R26).
final class NewPriceProposal extends RecurringProposal {
  const NewPriceProposal(
    super.candidate, {
    required this.rule,
    required this.from,
    required this.oldPrice,
  });

  final RecurringRule rule;

  /// The rule's next due date after today.
  final CalendarDate from;
  final Money oldPrice;
  Money get newPrice => candidate.amount;

  @override
  bool get ticked => true;
}

/// The recurring payments of the files (R25): payees whose expenses come
/// every month (25 to 35 days apart, amounts within 10 %), or one of whose
/// lines is a direct debit, a loan instalment, bank fees, or a payment to
/// a subscription of the placement table, an insurer or a loan company
/// (spec 0010, R13), these words looked for in the key then in the label's
/// words (spec 0016, R13); and a payee whose single line looks yearly
/// (spec 0016, R30). Salaries, withdrawals, refunds and ignored lines are
/// never recurring; lines left out of the calculation are (spec 0016, R2).
/// Every line of the files counts, not only those of the sizing period
/// (spec 0010, R2).
List<RecurringCandidate> findRecurring(List<ImportEntry> entries) {
  final byKey = <String, List<ImportEntry>>{};
  for (final entry in entries) {
    if (entry.kind != ImportLineKind.expense || entry.payeeKey.isEmpty) {
      continue;
    }
    (byKey[entry.payeeKey] ??= []).add(entry);
  }
  final candidates = <RecurringCandidate>[];
  for (final MapEntry(key: key, value: lines) in byKey.entries) {
    lines.sort((a, b) => a.line.date.compareTo(b.line.date));
    final monthly = lines.length >= 2 && _everyMonth(lines);
    final yearly = !monthly && lines.length == 1 && lines.single.looksYearly;
    final byWords = lines.any(
      (e) =>
          isDirectDebit(e.line) ||
          _isInstalmentOrFees(e.line) ||
          e.holdsAny(_recurringWords),
    );
    if (!monthly && !yearly && !byWords) continue;
    candidates.add(
      RecurringCandidate(
        payee: lines.last.payee,
        payeeKey: key,
        entries: lines,
        monthly: monthly,
        yearly: yearly,
        subscriptionByWords: lines.any((e) => e.holdsAny(_subscriptionWords)),
      ),
    );
  }
  return candidates;
}

final _subscriptionWords = normalizedKeywords(subscriptionKeywords);
final _recurringWords = normalizedKeywords([
  ...subscriptionKeywords,
  ...insurerKeywords,
  ...loanKeywords,
]);

/// Every gap 25 to 35 days, every amount within 10 % of every other.
bool _everyMonth(List<ImportEntry> lines) {
  for (var i = 1; i < lines.length; i++) {
    final days = lines[i - 1].line.date.daysUntil(lines[i].line.date);
    if (days < 25 || days > 35) return false;
  }
  final amounts = lines.map((e) => e.spending.minor.abs()).toList()..sort();
  return withinTenPercent(
    Money(amounts.first, lines.first.line.amount.currency),
    Money(amounts.last, lines.first.line.amount.currency),
  );
}

/// A loan instalment or bank fees, by the label's words (R25).
bool _isInstalmentOrFees(ImportLine line) =>
    RegExp(r'(?<![A-Z])(ECH PRET|F COTIS)(?![A-Z])')
        .hasMatch(foldText(line.label).toUpperCase());

/// Matches [candidates] with the budget's recurring [rules] (R26) and
/// proposes new operations for the others (R27). [today] decides the next
/// due dates.
List<RecurringProposal> recurringProposals(
  List<RecurringCandidate> candidates, {
  required List<RecurringRule> rules,
  required CalendarDate today,
}) {
  final proposals = <RecurringProposal>[];
  final matched = <String>{};
  for (final candidate in candidates) {
    final rule = _matchingRule(candidate, rules, matched)?.rule;
    if (rule == null) {
      proposals.add(
        NewRecurringProposal(
          candidate,
          startDate: switch (candidate.monthOfYear) {
            final month? => nextYearlyDueDate(
              candidate.dayOfMonth,
              month,
              today,
            ),
            null => nextMonthlyDueDate(candidate.dayOfMonth, today),
          },
        ),
      );
      continue;
    }
    matched.add(rule.id);
    // An instalment plan is recognised, never given a new price: that
    // would change its total (spec 0018, R27).
    if (rule.isInstalments) continue;
    final from = rule
        .dueDatesBetween(today.addDays(1), today.addDays(400))
        .firstOrNull;
    if (from == null) continue;
    final price = rule.priceOn(from);
    if (price != candidate.amount) {
      proposals.add(
        NewPriceProposal(candidate, rule: rule, from: from, oldPrice: price),
      );
    }
  }
  return proposals;
}

/// The recurring rule of the budget [candidate] is (R26), among [rules]
/// not [taken] yet: the one with its payee key ([byKey]), or else one due
/// within 5 days of one of its lines at that line's amount.
({RecurringRule rule, bool byKey})? _matchingRule(
  RecurringCandidate candidate,
  List<RecurringRule> rules,
  Set<String> taken,
) {
  final open = [
    for (final rule in rules)
      if (!taken.contains(rule.id)) rule,
  ];
  for (final rule in open) {
    if (rule.payeeKey != null && rule.payeeKey == candidate.payeeKey) {
      return (rule: rule, byKey: true);
    }
  }
  for (final rule in open) {
    for (final entry in candidate.entries) {
      final date = entry.line.date;
      final dues = rule.dueDatesBetween(date.addDays(-5), date.addDays(5));
      if (dues.any((due) => rule.priceOn(due) == entry.spending)) {
        return (rule: rule, byKey: false);
      }
    }
  }
  return null;
}

/// Spec 0017, R9: a payee with no envelope found as a recurring payment
/// over the files ([findRecurring]), ticked or not, is not to check. Every
/// line of its payee key that has no envelope goes:
/// 1. to the envelope of the budget's recurring payment it matches (R26,
///    among [recurringRules], matched in the same order as
///    [recurringProposals]), sure when matched by payee key, a guess when
///    matched by amount and date ([PlacementSource.recurring]);
/// 2. otherwise, or when that envelope is archived, to Misc, the default
///    envelope of [envelopes], for now ([PlacementSource.miscForNow]).
///
/// A line placed in Gifts, or a yearly payment, starts left out of the
/// calculation, as a line placed by a keyword does (spec 0016, R22, R33).
/// Pure: lines that already have an envelope are left as they are.
List<ImportEntry> placeRecurringPayees(
  List<ImportEntry> entries, {
  required List<Envelope> envelopes,
  List<RecurringRule> recurringRules = const [],
}) {
  final active = {
    for (final envelope in envelopes)
      if (envelope.archivedOn == null) envelope.id,
  };
  final misc = envelopes
      .where((e) => e.isDefault && e.archivedOn == null)
      .firstOrNull
      ?.id;
  final gifts = giftsEnvelopeIdIn(envelopes);
  final placements =
      <String, ({String envelopeId, PlacementSource source, bool guess})>{};
  final taken = <String>{};
  for (final candidate in findRecurring(entries)) {
    final match = _matchingRule(candidate, recurringRules, taken);
    if (match != null) taken.add(match.rule.id);
    if (candidate.envelopeId != null) continue;
    if (match != null && active.contains(match.rule.envelopeId)) {
      placements[candidate.payeeKey] = (
        envelopeId: match.rule.envelopeId,
        source: PlacementSource.recurring,
        guess: !match.byKey,
      );
    } else if (misc != null) {
      placements[candidate.payeeKey] = (
        envelopeId: misc,
        source: PlacementSource.miscForNow,
        guess: false,
      );
    }
  }
  if (placements.isEmpty) return entries;
  return [
    for (final entry in entries)
      if (placements[entry.payeeKey] case final placement?
          when entry.envelopeId == null && entry.isPlaceable && !entry.leftOut)
        entry.copyWith(
          envelopeId: placement.envelopeId,
          source: placement.source,
          guess: placement.guess,
          leftOut: placement.envelopeId == gifts || entry.looksYearly,
        )
      else
        entry,
  ];
}

/// The first day after [today] that is [day] of a month (clamped to the
/// month's last day).
CalendarDate nextMonthlyDueDate(int day, CalendarDate today) {
  final thisMonth = CalendarDate.clamped(today.year, today.month, day);
  return thisMonth > today
      ? thisMonth
      : CalendarDate.clamped(today.year, today.month + 1, day);
}

/// The first day after [today] that is [day] of [month] (clamped to the
/// month's last day): a yearly payment starts there, nothing is posted for
/// the past (spec 0016, R32).
CalendarDate nextYearlyDueDate(int day, int month, CalendarDate today) {
  final thisYear = CalendarDate.clamped(today.year, month, day);
  return thisYear > today
      ? thisYear
      : CalendarDate.clamped(today.year + 1, month, day);
}

/// A salary found in the files, per period (R28).
final class SalaryFound {
  const SalaryFound({
    required this.payee,
    required this.payeeKey,
    required this.basis,
    required this.amount,
    required this.payDay,
  });

  final String payee;
  final String payeeKey;
  final AmountBasis basis;

  /// Per period, not rounded (R28).
  final Money amount;

  /// The latest line's day.
  final int payDay;
}

/// The salaries of [entries], one per payee (R28): salaries of a payee in
/// one period are summed (a bonus), then averaged over the covered
/// periods, or brought to one period.
List<SalaryFound> findSalaries(
  List<ImportEntry> entries, {
  required ImportRange range,
  required PeriodRule rule,
  required BudgetPeriod current,
  required Currency currency,
}) {
  final byKey = <String, List<ImportEntry>>{};
  for (final entry in entries) {
    if (entry.kind != ImportLineKind.salary) continue;
    (byKey[entry.payeeKey] ??= []).add(entry);
  }
  return [
    for (final MapEntry(key: key, value: lines) in byKey.entries)
      if (_perPeriod(
            lines,
            (e) => e.line.amount,
            range: range,
            rule: rule,
            current: current,
            currency: currency,
          )
          case (final basis, final numerator, final denominator)
          when numerator > 0)
        SalaryFound(
          payee: basis.entries.first.payee,
          payeeKey: key,
          basis: basis,
          amount: _rounded(numerator, denominator, currency),
          payDay: basis.entries.first.line.date.day,
        ),
  ];
}

/// What the import proposes for an income (R29).
sealed class IncomeProposal {
  const IncomeProposal(this.salary);

  final SalaryFound salary;

  bool get ticked => true;
}

/// A new planned amount for an existing income, from the current period.
final class IncomeAmountProposal extends IncomeProposal {
  const IncomeAmountProposal(
    super.salary, {
    required this.income,
    required this.oldAmount,
  });

  final Income income;
  final Money oldAmount;
  Money get newAmount => salary.amount;
}

/// A new income, for the first household member, labelled with the payee.
final class NewIncomeProposal extends IncomeProposal {
  const NewIncomeProposal(super.salary);
}

/// Matches [salaries] with the budget's [incomes] (R29). An income
/// matches when it has the salary's payee key, or when its planned amount
/// in [current] is within 10 % and its pay day within 5 days.
List<IncomeProposal> incomeProposals(
  List<SalaryFound> salaries, {
  required List<Income> incomes,
  required List<IncomeAmount> amounts,
  required BudgetPeriod current,
}) {
  final open = [
    for (final income in incomes)
      if (income.countsIn(current)) income,
  ];
  Money? planned(Income income) => EffectiveSchedule([
    for (final amount in amounts)
      if (amount.incomeId == income.id) Effective(amount.from, amount.amount),
  ]).valueAt(current.start);

  final proposals = <IncomeProposal>[];
  for (final salary in salaries) {
    Income? match = open
        .where((i) => i.payeeKey != null && i.payeeKey == salary.payeeKey)
        .firstOrNull;
    match ??= open.where((income) {
      final amount = planned(income);
      final day = income.payDay;
      return amount != null &&
          day != null &&
          withinTenPercent(amount, salary.amount) &&
          _dayDistance(day, salary.payDay) <= 5;
    }).firstOrNull;
    if (match == null) {
      proposals.add(NewIncomeProposal(salary));
      continue;
    }
    open.remove(match);
    final old = planned(match);
    if (old != salary.amount) {
      proposals.add(
        IncomeAmountProposal(
          salary,
          income: match,
          oldAmount: old ?? Money.zero(salary.amount.currency),
        ),
      );
    }
  }
  return proposals;
}

/// Days between two days of the month, across the month's end: the 30th
/// and the 2nd are 3 days apart.
int _dayDistance(int a, int b) {
  final d = (a - b).abs();
  return d < 31 - d ? d : 31 - d;
}

/// The deferred-debit hint (R14): the card totals of months where the
/// files hold no card payment, summed; null when there is none.
Money? deferredCardHint(List<ImportEntry> entries, Currency currency) {
  final paidByCard = {
    for (final entry in entries)
      if (entry.kind != ImportLineKind.cardTotal &&
          isCardPayment(entry.line.label))
        (entry.line.date.year, entry.line.date.month),
  };
  final totals = [
    for (final entry in entries)
      if (entry.kind == ImportLineKind.cardTotal &&
          !paidByCard.contains((entry.line.date.year, entry.line.date.month)))
        entry.spending,
  ];
  return totals.isEmpty ? null : Money.sum(totals, currency);
}
