import 'calendar_date.dart';
import 'effective_schedule.dart';
import 'entities.dart';
import 'ids.dart';
import 'money.dart';

enum RecurrenceFrequency { monthly, yearly }

/// What a recurring payment is (spec 0018, R1).
enum RecurringKind {
  /// An amount on a given day, with nothing to cancel or renew: rent,
  /// energy, a loan, a tax.
  directDebit,

  /// Something that can be cancelled, with its commitment and renewal (spec
  /// 0011).
  subscription,

  /// A purchase paid in a number of monthly payments of a total (spec 0018,
  /// R11 to R21).
  instalments,
}

/// How the person enters a recurring rule's price. Both modes are stored the
/// same way, as a price history; only the editing screen differs.
enum PricingMode {
  /// One price, changed from a given date when it goes up or down.
  fixed,

  /// A price for each month, such as a variable energy bill. A month with no
  /// price uses the last one entered before it.
  perMonth,
}

/// A transaction that repeats, such as a subscription or the rent.
///
/// Its occurrences are posted as transactions automatically on their due
/// date. A posted occurrence can then be edited like any transaction.
final class RecurringRule {
  RecurringRule({
    required this.id,
    required this.name,
    required this.envelopeId,
    required this.frequency,
    required this.dayOfMonth,
    required this.startDate,
    required List<Effective<Money>> prices,
    this.monthOfYear,
    this.endDate,
    this.pricingMode = PricingMode.fixed,
    this.payeeKey,
    this.kind = RecurringKind.directDebit,
    this.commitmentEnd,
    this.renewalMonths,
  }) : prices = EffectiveSchedule(prices) {
    if (dayOfMonth < 1 || dayOfMonth > 31) {
      throw ArgumentError.value(dayOfMonth, 'dayOfMonth', 'must be 1 to 31');
    }
    if (frequency == RecurrenceFrequency.yearly &&
        (monthOfYear == null || monthOfYear! < 1 || monthOfYear! > 12)) {
      throw ArgumentError.value(monthOfYear, 'monthOfYear', 'must be 1 to 12');
    }
    if (this.prices.isEmpty) {
      throw ArgumentError.value(prices, 'prices', 'needs at least one price');
    }
    if (endDate != null && endDate! < startDate) {
      throw ArgumentError(
        'endDate ($endDate) is before startDate ($startDate)',
      );
    }
    if (renewalMonths != null && !renewalTerms.contains(renewalMonths)) {
      throw ArgumentError.value(
        renewalMonths,
        'renewalMonths',
        'must be one of $renewalTerms',
      );
    }
    if (kind == RecurringKind.instalments) {
      if (frequency != RecurrenceFrequency.monthly) {
        throw ArgumentError.value(
          frequency,
          'frequency',
          'an instalment plan is monthly',
        );
      }
      if (endDate == null) {
        throw ArgumentError.value(
          endDate,
          'endDate',
          'an instalment plan has a last payment',
        );
      }
      if (dueDatesBetween(startDate, endDate!).length < 2) {
        throw ArgumentError(
          'an instalment plan has at least 2 payments '
          '($startDate to $endDate)',
        );
      }
    }
  }

  /// The renewal terms a subscription can have, in months (spec 0011, R1).
  static const renewalTerms = [1, 3, 6, 12, 24];

  final String id;
  final String name;
  final String envelopeId;
  final RecurrenceFrequency frequency;

  /// Due day; 29 to 31 fall back to the last day of shorter months.
  final int dayOfMonth;

  /// Due month, for yearly rules only.
  final int? monthOfYear;

  /// No occurrence before this day.
  final CalendarDate startDate;

  /// No occurrence after this day, if set (subscription cancelled, the last
  /// payment of an instalment plan).
  final CalendarDate? endDate;

  final PricingMode pricingMode;

  /// The payee key of the bank lines it was created from, by a bank import
  /// (spec 0009, R26, R27); null otherwise.
  final String? payeeKey;

  /// Direct debit, subscription or instalments (spec 0018, R1).
  final RecurringKind kind;

  /// A subscription or a contract (spec 0011, R1), with its commitment.
  /// The contract fields are read for subscriptions only.
  bool get isSubscription => kind == RecurringKind.subscription;

  /// An instalment plan (spec 0018, R11).
  bool get isInstalments => kind == RecurringKind.instalments;

  /// Its first payment is today or earlier: a payment may have been posted.
  /// From then on, it can no longer change to or from instalments (spec
  /// 0018, R6).
  bool hasStarted(CalendarDate today) => startDate <= today;

  /// Whether, when editing it on [today], its kind can change to [to] (spec
  /// 0018, R6): between direct debit and subscription at any time; to or
  /// from instalments only while it has not started.
  bool canChangeKind(RecurringKind to, CalendarDate today) {
    if (to == kind) return true;
    if (to == RecurringKind.instalments || isInstalments) {
      return !hasStarted(today);
    }
    return true;
  }

  /// The end of the commitment as entered, if any. Distinct from [endDate],
  /// the last payment: the payments go on after it unless they were stopped
  /// (R5).
  final CalendarDate? commitmentEnd;

  /// The commitment renews automatically for this many months
  /// ([renewalTerms]); null when it does not renew.
  final int? renewalMonths;

  /// Price history. An occurrence costs the price in force on its due date;
  /// one due before the first price uses the first price.
  final EffectiveSchedule<Money> prices;

  /// Price of the occurrence due on [dueDate].
  Money priceOn(CalendarDate dueDate) =>
      prices.valueAt(dueDate) ?? prices.changes.first.value;

  /// Due dates between [from] and [to], both included, in order.
  Iterable<CalendarDate> dueDatesBetween(
    CalendarDate from,
    CalendarDate to,
  ) sync* {
    final first = from > startDate ? from : startDate;
    final last = endDate == null || to < endDate! ? to : endDate!;
    if (last < first) return;

    if (frequency == RecurrenceFrequency.monthly) {
      for (var monthOffset = 0; ; monthOffset++) {
        final due = CalendarDate.clamped(
          first.year,
          first.month + monthOffset,
          dayOfMonth,
        );
        if (due > last) return;
        if (due >= first) yield due;
      }
    } else {
      for (var year = first.year; year <= last.year; year++) {
        final due = CalendarDate.clamped(year, monthOfYear!, dayOfMonth);
        if (due >= first && due <= last) yield due;
      }
    }
  }

  /// Occurrences due between [from] and [to], both included.
  Iterable<RecurringOccurrence> occurrencesBetween(
    CalendarDate from,
    CalendarDate to,
  ) => dueDatesBetween(from, to).map(
    (due) =>
        RecurringOccurrence(rule: this, dueDate: due, amount: priceOn(due)),
  );

  /// The end of the commitment in force on [today] (spec 0011, R3), or null
  /// with no commitment date. With no renewal, [commitmentEnd]. With one,
  /// the first date of [commitmentEnd], + term, + 2 × term… that is [today]
  /// or later; its day falls on the last day of shorter months, like due
  /// dates.
  CalendarDate? currentCommitmentEnd(CalendarDate today) {
    final end = commitmentEnd;
    final term = renewalMonths;
    if (end == null || term == null || end >= today) return end;
    // Starts close to today, then steps term by term.
    final monthsLate = (today.year - end.year) * 12 + today.month - end.month;
    var terms = monthsLate ~/ term;
    while (true) {
      final date = CalendarDate.clamped(
        end.year,
        end.month + terms * term,
        end.day,
      );
      if (date >= today) return date;
      terms++;
    }
  }

  /// Where the subscription stands on [today] (spec 0011, R4).
  SubscriptionStatus subscriptionStatus(CalendarDate today) {
    if (endDate != null && endDate! < today) {
      return const SubscriptionStatus._(SubscriptionState.ended, null);
    }
    final end = currentCommitmentEnd(today);
    if (end != null && renewalMonths != null) {
      return SubscriptionStatus._(SubscriptionState.renewsOn, end);
    }
    if (end != null && end >= today) {
      return SubscriptionStatus._(SubscriptionState.committedUntil, end);
    }
    return const SubscriptionStatus._(SubscriptionState.noCommitment, null);
  }
}

/// The states of a subscription (spec 0011, R4), in the order they are
/// decided.
enum SubscriptionState {
  /// Its last payment date is past.
  ended,

  /// A commitment that ends on [SubscriptionStatus.date], today or later,
  /// with no renewal.
  committedUntil,

  /// A commitment that renews on [SubscriptionStatus.date].
  renewsOn,

  /// No commitment date, or one that is past with no renewal: it can be
  /// cancelled now.
  noCommitment,
}

/// The state of a subscription on a given day, with the date that goes with
/// it.
final class SubscriptionStatus {
  const SubscriptionStatus._(this.state, this.date);

  /// How many days ahead a commitment end or renewal counts as soon (spec
  /// 0011, R6, R8).
  static const soonDays = 60;

  final SubscriptionState state;

  /// The current commitment end, for [SubscriptionState.committedUntil] and
  /// [SubscriptionState.renewsOn]; null otherwise.
  final CalendarDate? date;

  /// Its commitment ends or renews within [soonDays] of [today].
  bool isSoon(CalendarDate today) =>
      date != null && date! <= today.addDays(soonDays);

  @override
  bool operator ==(Object other) =>
      other is SubscriptionStatus && other.state == state && other.date == date;

  @override
  int get hashCode => Object.hash(state, date);

  @override
  String toString() => 'SubscriptionStatus($state, $date)';
}

/// What recurring payments cost over the next 12 months, at their prices
/// (spec 0008, R21; spec 0011, R6).
final class RecurringCost {
  const RecurringCost._(this.perYear);

  /// The occurrences of [rules] due from [today] to 12 months later, the
  /// day before excluded.
  factory RecurringCost.of(
    Iterable<RecurringRule> rules, {
    required CalendarDate today,
    required Currency currency,
  }) {
    final last = today.addMonths(12).addDays(-1);
    return RecurringCost._(
      Money.sum([
        for (final rule in rules)
          for (final o in rule.occurrencesBetween(today, last)) o.amount,
      ], currency),
    );
  }

  /// The total of the next 12 months.
  final Money perYear;

  /// Its average per month.
  Money get perMonth => perYear.divideTruncated(12);
}

/// One due occurrence of a [RecurringRule].
final class RecurringOccurrence {
  const RecurringOccurrence({
    required this.rule,
    required this.dueDate,
    required this.amount,
  });

  final RecurringRule rule;
  final CalendarDate dueDate;
  final Money amount;

  /// Id of the transaction posted for this occurrence. Every device derives
  /// the same one (see [EnveloIds.occurrenceId]).
  String get transactionId => EnveloIds.occurrenceId(rule.id, dueDate);

  /// The transaction to post for this occurrence.
  Transaction toTransaction() => Transaction(
    id: transactionId,
    date: dueDate,
    amount: amount,
    envelopeId: rule.envelopeId,
    description: rule.name,
    recurringRuleId: rule.id,
  );
}
