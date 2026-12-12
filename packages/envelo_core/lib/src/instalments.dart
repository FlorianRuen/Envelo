import 'calendar_date.dart';
import 'effective_schedule.dart';
import 'entities.dart';
import 'ids.dart';
import 'money.dart';
import 'recurring.dart';

/// Why an instalment plan cannot be saved (spec 0018, R12, R13, R21).
enum InstalmentPlanError {
  /// No number of payments chosen: "Choose the number of payments".
  countMissing,

  /// A number outside [InstalmentPlan.minCount] to [InstalmentPlan.maxCount]:
  /// "From 2 to 60 payments".
  countOutOfRange,

  /// Fewer payments than those already taken (R21).
  countBelowTaken,

  /// Less than one cent a payment: "The total is too small for 3 payments".
  totalTooSmall,
}

/// A purchase paid in a number of monthly payments (spec 0018, R11 to R21).
///
/// Nothing of it is stored but a recurring rule's fields: its first payment
/// is the rule's start date, its last one the end date, its day the due
/// day, and its amounts the price history (Data). The number of payments
/// and the total are derived from them (decision Q3).
final class InstalmentPlan {
  InstalmentPlan._(this.dueDates, this.amounts, {this.ruleId})
    : assert(dueDates.length == amounts.length);

  /// Divides [total] into [count] monthly payments from [firstPayment]
  /// (R13, R15): every payment is the total divided by the number, rounded
  /// down, and the cents left over go on the first one. The payments fall
  /// on the first payment's day, or on the last day of a shorter month.
  ///
  /// Throws an [ArgumentError] when [check] finds an error.
  factory InstalmentPlan.split({
    required Money total,
    required int count,
    required CalendarDate firstPayment,
  }) {
    final error = check(total: total, count: count);
    if (error != null) {
      throw ArgumentError('$error: $total in $count payments');
    }
    final each = total.minor ~/ count;
    final first = total.minor - each * (count - 1);
    return InstalmentPlan._(
      [
        for (var i = 0; i < count; i++)
          CalendarDate.clamped(
            firstPayment.year,
            firstPayment.month + i,
            firstPayment.day,
          ),
      ],
      [
        Money(first, total.currency),
        for (var i = 1; i < count; i++) Money(each, total.currency),
      ],
    );
  }

  /// The plan of an instalment [rule], from its dates and prices; null for
  /// another kind. Computed once per rule.
  static InstalmentPlan? of(RecurringRule rule) {
    if (!rule.isInstalments) return null;
    return _plans[rule] ??= () {
      final dates = rule.dueDatesBetween(rule.startDate, rule.endDate!);
      return InstalmentPlan._(dates.toList(), [
        for (final due in dates) rule.priceOn(due),
      ], ruleId: rule.id);
    }();
  }

  static final _plans = Expando<InstalmentPlan>('instalment plans');

  /// The fewest and most payments a plan can have (R12).
  static const minCount = 2;
  static const maxCount = 60;

  /// The numbers offered as pills, before "Other" (R11).
  static const countPills = [2, 3, 4, 10, 12];

  /// What stops [total] in [count] payments from being saved, or null (R12,
  /// R13). [taken] is the number of payments already taken of a plan being
  /// edited (R21).
  static InstalmentPlanError? check({
    required Money total,
    required int? count,
    int taken = 0,
  }) {
    if (count == null) return InstalmentPlanError.countMissing;
    if (count < minCount || count > maxCount) {
      return InstalmentPlanError.countOutOfRange;
    }
    if (count < taken) return InstalmentPlanError.countBelowTaken;
    if (total.minor < count) return InstalmentPlanError.totalTooSmall;
    return null;
  }

  /// The id of the rule it was read from; null for a plan just divided.
  final String? ruleId;

  /// The payments' dates, in order.
  final List<CalendarDate> dueDates;

  /// The payments' amounts at the plan's prices, in the order of
  /// [dueDates].
  final List<Money> amounts;

  int get count => dueDates.length;

  CalendarDate get firstPayment => dueDates.first;
  CalendarDate get lastPayment => dueDates.last;

  /// The due day: the first payment's.
  int get dayOfMonth => firstPayment.day;

  Money get total => Money.sum(amounts, amounts.first.currency);

  /// The first payment's amount, which carries the left-over cents.
  Money get firstAmount => amounts.first;

  /// The amount of the payments after the first one.
  Money get otherAmount => amounts[1];

  /// Every payment has the same amount: the total divides exactly (R14).
  bool get isEven => amounts.every((amount) => amount == amounts.first);

  /// The price history to store (Data): the first payment's amount from
  /// the first payment, then a new price from each payment whose amount
  /// differs from the one before. One price when the total divides exactly.
  List<Effective<Money>> get prices => [
    for (var i = 0; i < count; i++)
      if (i == 0 || amounts[i] != amounts[i - 1])
        Effective(dueDates[i], amounts[i]),
  ];

  /// The payments due on [today] or before: those already taken (R21).
  int takenOn(CalendarDate today) =>
      dueDates.where((due) => due <= today).length;

  /// What is left to pay after [today], at the plan's amounts (R18).
  InstalmentsLeft leftAfter(CalendarDate today) {
    var count = 0;
    var total = Money.zero(amounts.first.currency);
    for (var i = 0; i < dueDates.length; i++) {
      if (dueDates[i] <= today) continue;
      count++;
      total += amounts[i];
    }
    return InstalmentsLeft._(count, total);
  }

  late final Map<String, int> _numbers = {
    if (ruleId != null)
      for (var i = 0; i < dueDates.length; i++)
        EnveloIds.occurrenceId(ruleId!, dueDates[i]): i + 1,
  };

  /// Which instalment the transaction [transactionId] is (R17), found from
  /// its id (ADR 0004): it stays right when its amount or date is edited.
  /// Null when it is not one of this plan's payments.
  InstalmentNumber? numberOf(String transactionId) {
    final number = _numbers[transactionId];
    return number == null ? null : InstalmentNumber._(number, count);
  }

  /// The new amounts of the payments already posted when a started plan
  /// [before] becomes [after] (R21): those still at [before]'s amount for
  /// their due date get [after]'s; a payment changed by hand keeps its
  /// amount, a deleted one stays deleted. Transaction id to its new amount,
  /// for those that change.
  static Map<String, Money> repriced({
    required RecurringRule before,
    required RecurringRule after,
    required Iterable<Transaction> transactions,
  }) {
    final old = of(before);
    final plan = of(after);
    if (old == null || plan == null || before.id != after.id) return const {};
    final byId = {
      for (final t in transactions)
        if (t.recurringRuleId == before.id) t.id: t,
    };
    final changes = <String, Money>{};
    for (var i = 0; i < old.count; i++) {
      final due = old.dueDates[i];
      final transaction = byId[EnveloIds.occurrenceId(before.id, due)];
      if (transaction == null ||
          transaction.kind != TransactionKind.expense ||
          transaction.amount != old.amounts[i] ||
          due < after.startDate ||
          due > after.endDate!) {
        continue;
      }
      final amount = after.priceOn(due);
      if (amount != transaction.amount) changes[transaction.id] = amount;
    }
    return changes;
  }
}

/// Which instalment a payment is: "2/4", "Last instalment" (R17).
final class InstalmentNumber {
  const InstalmentNumber._(this.number, this.count);

  /// From 1.
  final int number;
  final int count;

  bool get isLast => number == count;

  @override
  bool operator ==(Object other) =>
      other is InstalmentNumber &&
      other.number == number &&
      other.count == count;

  @override
  int get hashCode => Object.hash(number, count);

  @override
  String toString() => '$number/$count';
}

/// What is left to pay on a plan (R18): the payments due after a day.
final class InstalmentsLeft {
  const InstalmentsLeft._(this.count, this.total);

  final int count;
  final Money total;

  /// No payment left: the last one is today or past.
  bool get paidOff => count == 0;

  @override
  String toString() => 'InstalmentsLeft($count, $total)';
}
