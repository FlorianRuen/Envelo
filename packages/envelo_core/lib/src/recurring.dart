import 'calendar_date.dart';
import 'effective_schedule.dart';
import 'entities.dart';
import 'ids.dart';
import 'money.dart';

enum RecurrenceFrequency { monthly, yearly }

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
  }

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

  /// No occurrence after this day, if set (subscription cancelled).
  final CalendarDate? endDate;

  final PricingMode pricingMode;

  /// The payee key of the bank lines it was created from, by a bank import
  /// (spec 0009, R26, R27); null otherwise.
  final String? payeeKey;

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
