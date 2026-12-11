import 'calendar_date.dart';
import 'money.dart';
import 'period.dart';

/// A budget category, such as Rent, Groceries or Outings.
final class Envelope {
  const Envelope({
    required this.id,
    required this.name,
    this.icon,
    this.color,
    this.sortOrder = 0,
    this.isDefault = false,
    this.archivedOn,
  });

  final String id;
  final String name;

  /// Icon key chosen in the app; the domain does not interpret it.
  final String? icon;

  /// ARGB colour chosen in the app.
  final int? color;

  final int sortOrder;

  /// The "Misc" envelope created at setup. It cannot be deleted, so every
  /// transaction always has an envelope to go to.
  final bool isDefault;

  /// Archived envelopes disappear from periods that start on or after this
  /// day. Their past transactions stay in the history.
  final CalendarDate? archivedOn;

  bool isVisibleIn(BudgetPeriod period) =>
      archivedOn == null || period.start < archivedOn!;
}

/// The amount given to an envelope, from [from] onward.
///
/// Allocations are set once and carry over to every following period. A new
/// [Allocation] for the same envelope replaces the amount from its own date,
/// and earlier periods keep the old one.
final class Allocation {
  const Allocation({
    required this.envelopeId,
    required this.from,
    required this.amount,
  });

  final String envelopeId;
  final CalendarDate from;
  final Money amount;
}

/// A person in the household. Used to label incomes.
final class HouseholdMember {
  const HouseholdMember({required this.id, required this.name});

  final String id;
  final String name;
}

/// A regular income, such as a salary.
final class Income {
  const Income({
    required this.id,
    required this.label,
    this.memberId,
    this.payDay,
    this.archivedOn,
    this.payeeKey,
  });

  final String id;
  final String label;

  /// The payee key of the salary it was created or updated from, by a bank
  /// import (spec 0009, R29); null otherwise.
  final String? payeeKey;

  /// The [HouseholdMember] who receives it, if any.
  final String? memberId;

  /// Day of the month it usually arrives. Informational: periods follow the
  /// [PeriodRule], not each salary's pay day.
  final int? payDay;

  /// Not counted in periods that start on or after this day.
  final CalendarDate? archivedOn;

  bool countsIn(BudgetPeriod period) =>
      archivedOn == null || period.start < archivedOn!;
}

/// The planned amount of an [Income], from [from] onward (a raise adds one).
final class IncomeAmount {
  const IncomeAmount({
    required this.incomeId,
    required this.from,
    required this.amount,
  });

  final String incomeId;
  final CalendarDate from;
  final Money amount;
}

/// The amount actually received for an [Income] in the period starting on
/// [periodStart], when it differs from the planned one. Optional.
final class IncomeOverride {
  const IncomeOverride({
    required this.incomeId,
    required this.periodStart,
    required this.amount,
  });

  final String incomeId;
  final CalendarDate periodStart;
  final Money amount;
}

enum TransactionKind {
  /// Money spent from the envelope. The default when adding a transaction.
  expense,

  /// Money given back to the envelope, such as a returned purchase.
  refund,
}

/// A movement of money in an envelope.
final class Transaction {
  const Transaction({
    required this.id,
    required this.date,
    required this.amount,
    required this.envelopeId,
    this.kind = TransactionKind.expense,
    this.description,
    this.recurringRuleId,
  });

  final String id;
  final CalendarDate date;

  /// Always positive; [kind] gives the direction.
  final Money amount;

  /// Every transaction belongs to an envelope ("Misc" when nothing else fits).
  final String envelopeId;

  final TransactionKind kind;
  final String? description;

  /// Set when the transaction was posted by a recurring rule.
  final String? recurringRuleId;

  /// What it adds to the envelope's spent amount: positive for an expense,
  /// negative for a refund.
  Money get spending => kind == TransactionKind.expense ? amount : -amount;
}
