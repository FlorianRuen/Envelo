import 'calendar_date.dart';
import 'instalments.dart';
import 'money.dart';
import 'period.dart';
import 'recurring.dart';

/// A recurring payment as Recurring shows it (spec 0008, R22): its payment
/// of the current period, or else its next one.
final class RecurringPayment {
  const RecurringPayment({
    required this.rule,
    required this.occurrence,
    required this.paid,
  });

  final RecurringRule rule;
  final RecurringOccurrence occurrence;

  /// Its payment of the current period is posted: "Paid · Dec 1".
  final bool paid;
}

/// A subscription as Recurring shows it: its rule and its state today
/// (spec 0011, R4).
typedef SubscriptionEntry = ({RecurringRule rule, SubscriptionStatus status});

/// Recurring in three groups (spec 0018, R7): the direct debits, the
/// subscriptions and the instalment plans, each with its summary, and the
/// ended payments of every kind.
final class RecurringOverview {
  const RecurringOverview._({
    required this.cost,
    required this.directDebits,
    required this.directDebitsCost,
    required this.subscriptions,
    required this.subscriptionsCost,
    required this.instalments,
    required this.leftToPay,
    required this.ended,
  });

  /// Groups [rules] on [today], in the budget [period] that holds it.
  /// [posted] holds the ids of the transactions posted, to tell a payment
  /// of the period already taken.
  factory RecurringOverview.of(
    Iterable<RecurringRule> rules, {
    required BudgetPeriod period,
    required CalendarDate today,
    required Currency currency,
    required Set<String> posted,
  }) {
    final directDebits = <RecurringPayment>[];
    final subscriptions = <SubscriptionEntry>[];
    final instalments = <RecurringPayment>[];
    final ended = <RecurringRule>[];

    // Its payment of the period, or its next one; null when there is none.
    RecurringPayment? payment(RecurringRule rule) {
      final due = rule.occurrencesBetween(period.start, period.end).firstOrNull;
      if (due != null) {
        return RecurringPayment(
          rule: rule,
          occurrence: due,
          paid: posted.contains(due.transactionId),
        );
      }
      final after = period.end.addDays(1);
      final from = rule.startDate > after ? rule.startDate : after;
      final next = rule
          .occurrencesBetween(from, from.addMonths(13))
          .firstOrNull;
      return next == null
          ? null
          : RecurringPayment(rule: rule, occurrence: next, paid: false);
    }

    for (final rule in rules) {
      switch (rule.kind) {
        case RecurringKind.directDebit:
          // Ended when it has no payment this period nor later (spec 0008,
          // R22, as before).
          final found = payment(rule);
          found == null ? ended.add(rule) : directDebits.add(found);
        case RecurringKind.subscription:
          final status = rule.subscriptionStatus(today);
          status.state == SubscriptionState.ended
              ? ended.add(rule)
              : subscriptions.add((rule: rule, status: status));
        case RecurringKind.instalments:
          // Listed until the day of its last payment, ended the day after
          // (R15).
          final found = rule.endDate! < today ? null : payment(rule);
          found == null ? ended.add(rule) : instalments.add(found);
      }
    }

    int byDate(RecurringPayment a, RecurringPayment b) =>
        a.occurrence.dueDate.compareTo(b.occurrence.dueDate);
    directDebits.sort(byDate);
    instalments.sort(byDate);
    _sortSubscriptions(subscriptions, today);
    // The most recently ended first.
    ended.sort(
      (a, b) => (b.endDate ?? b.startDate).compareTo(a.endDate ?? a.startDate),
    );

    return RecurringOverview._(
      cost: RecurringCost.of(rules, today: today, currency: currency),
      directDebits: directDebits,
      directDebitsCost: RecurringCost.of(
        directDebits.map((p) => p.rule),
        today: today,
        currency: currency,
      ),
      subscriptions: subscriptions,
      subscriptionsCost: RecurringCost.of(
        subscriptions.map((s) => s.rule),
        today: today,
        currency: currency,
      ),
      instalments: instalments,
      leftToPay: Money.sum([
        for (final p in instalments)
          InstalmentPlan.of(p.rule)!.leftAfter(today).total,
      ], currency),
      ended: ended,
    );
  }

  /// Spec 0011, R6's order: those that end or renew within
  /// [SubscriptionStatus.soonDays], by date; then those committed until a
  /// later date, by date; then the others by monthly price, highest first,
  /// a yearly price counting for a twelfth.
  static void _sortSubscriptions(
    List<SubscriptionEntry> subscriptions,
    CalendarDate today,
  ) {
    int rank(SubscriptionEntry s) {
      if (s.status.isSoon(today)) return 0;
      if (s.status.state == SubscriptionState.committedUntil) return 1;
      return 2;
    }

    int monthly(RecurringRule rule) {
      final price = rule.priceOn(today).minor;
      return rule.frequency == RecurrenceFrequency.yearly ? price ~/ 12 : price;
    }

    // A stable sort: the rules' own order breaks ties.
    final order = {for (final (i, s) in subscriptions.indexed) s.rule: i};
    subscriptions.sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      if (byRank != 0) return byRank;
      final int byValue = rank(a) == 2
          ? monthly(b.rule).compareTo(monthly(a.rule))
          : a.status.date!.compareTo(b.status.date!);
      return byValue != 0 ? byValue : order[a.rule]!.compareTo(order[b.rule]!);
    });
  }

  /// What every payment not ended costs: the tiles PER MONTH and OVER 12
  /// MONTHS (spec 0008, R21).
  final RecurringCost cost;

  /// DIRECT DEBITS, by the date of their payment of the period or their
  /// next one.
  final List<RecurringPayment> directDebits;

  /// Its summary: "{perMonth} per month".
  final RecurringCost directDebitsCost;

  /// SUBSCRIPTIONS, in spec 0011, R6's order.
  final List<SubscriptionEntry> subscriptions;

  /// Its summary: "{perMonth} per month · {perYear} per year".
  final RecurringCost subscriptionsCost;

  /// IN INSTALMENTS, by the date of their payment of the period or their
  /// next one.
  final List<RecurringPayment> instalments;

  /// Its summary: what is left to pay on its plans (R18).
  final Money leftToPay;

  /// ENDED, every kind, the most recently ended first.
  final List<RecurringRule> ended;
}
