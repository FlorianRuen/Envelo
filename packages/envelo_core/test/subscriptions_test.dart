// Subscriptions: commitment, renewal and totals (spec 0011, R3, R4, R6),
// with the spec's examples.
import 'package:envelo_core/envelo_core.dart';
import 'package:test/test.dart';

CalendarDate d(String iso) => CalendarDate.parse(iso);
Money eur(num amount) => Money((amount * 100).round(), Currency.eur);

RecurringRule subscription({
  String name = 'Phone plan',
  RecurrenceFrequency frequency = RecurrenceFrequency.monthly,
  int day = 12,
  int? month,
  String start = '2026-01-01',
  String? end,
  String? commitment,
  int? renewal,
  num price = 19.99,
}) => RecurringRule(
  id: name,
  name: name,
  envelopeId: 'envelope',
  frequency: frequency,
  dayOfMonth: day,
  monthOfYear: month,
  startDate: d(start),
  endDate: end == null ? null : d(end),
  prices: [Effective(d(start), eur(price))],
  isSubscription: true,
  commitmentEnd: commitment == null ? null : d(commitment),
  renewalMonths: renewal,
);

void main() {
  final today = d('2026-12-12');

  test('a recurring rule is not a subscription by default', () {
    final rule = RecurringRule(
      id: 'rent',
      name: 'Rent',
      envelopeId: 'home',
      frequency: RecurrenceFrequency.monthly,
      dayOfMonth: 1,
      startDate: d('2026-01-01'),
      prices: [Effective(d('2026-01-01'), eur(800))],
    );
    expect(rule.isSubscription, isFalse);
    expect(rule.commitmentEnd, isNull);
    expect(rule.renewalMonths, isNull);
    expect(rule.currentCommitmentEnd(today), isNull);
  });

  test('the renewal term is 1, 3, 6, 12 or 24 months', () {
    for (final months in RecurringRule.renewalTerms) {
      expect(
        subscription(commitment: '2026-03-15', renewal: months).renewalMonths,
        months,
      );
    }
    expect(
      () => subscription(commitment: '2026-03-15', renewal: 2),
      throwsArgumentError,
    );
    expect(
      () => subscription(commitment: '2026-03-15', renewal: 0),
      throwsArgumentError,
    );
  });

  group('current commitment end (R3)', () {
    test('with no renewal, the commitment date, even when past', () {
      final rule = subscription(commitment: '2026-06-12');
      expect(rule.currentCommitmentEnd(today), d('2026-06-12'));
    });

    test('renews every 12 months: the next date of the series', () {
      // The spec's R3 example.
      final rule = subscription(commitment: '2026-03-15', renewal: 12);
      expect(rule.currentCommitmentEnd(today), d('2027-03-15'));
    });

    test('car insurance: 1 March 2027 on 12 December 2026', () {
      final rule = subscription(
        name: 'Car insurance',
        frequency: RecurrenceFrequency.yearly,
        day: 1,
        month: 3,
        price: 480,
        commitment: '2026-03-01',
        renewal: 12,
      );
      expect(rule.currentCommitmentEnd(today), d('2027-03-01'));
    });

    test('a commitment date today or later is the current end', () {
      final rule = subscription(commitment: '2026-12-12', renewal: 1);
      expect(rule.currentCommitmentEnd(today), d('2026-12-12'));
      expect(
        subscription(
          commitment: '2027-06-12',
          renewal: 24,
        ).currentCommitmentEnd(today),
        d('2027-06-12'),
      );
    });

    test('the day of the series it falls on is today', () {
      final rule = subscription(commitment: '2025-12-12', renewal: 3);
      expect(rule.currentCommitmentEnd(today), d('2026-12-12'));
      expect(rule.currentCommitmentEnd(d('2026-12-13')), d('2027-03-12'));
    });

    test('31 January every month clamps to the end of short months', () {
      final rule = subscription(commitment: '2027-01-31', renewal: 1);
      expect(rule.currentCommitmentEnd(d('2027-02-01')), d('2027-02-28'));
      expect(rule.currentCommitmentEnd(d('2027-03-01')), d('2027-03-31'));
      expect(rule.currentCommitmentEnd(d('2027-04-01')), d('2027-04-30'));
      expect(rule.currentCommitmentEnd(d('2028-02-01')), d('2028-02-29'));
    });

    test('a long way past: several terms later', () {
      final rule = subscription(commitment: '2020-08-31', renewal: 6);
      // 2020-08-31, 2021-02-28, 2021-08-31 … 2026-08-31, 2027-02-28.
      expect(rule.currentCommitmentEnd(today), d('2027-02-28'));
    });
  });

  group('state (R4)', () {
    test('phone plan: committed until 12 June 2027, then no commitment', () {
      final rule = subscription(commitment: '2027-06-12');
      final status = rule.subscriptionStatus(today);
      expect(status.state, SubscriptionState.committedUntil);
      expect(status.date, d('2027-06-12'));
      expect(status.isSoon(today), isFalse);
      // On the commitment date itself, still committed.
      expect(
        rule.subscriptionStatus(d('2027-06-12')).state,
        SubscriptionState.committedUntil,
      );
      // After it, no commitment, and the payments go on (R5).
      final after = rule.subscriptionStatus(d('2027-06-13'));
      expect(after.state, SubscriptionState.noCommitment);
      expect(after.date, isNull);
      expect(rule.dueDatesBetween(d('2027-06-13'), d('2027-08-31')), [
        d('2027-07-12'),
        d('2027-08-12'),
      ]);
    });

    test('car insurance: renews on 1 March, soon from 31 December', () {
      final rule = subscription(
        name: 'Car insurance',
        frequency: RecurrenceFrequency.yearly,
        day: 1,
        month: 3,
        price: 480,
        commitment: '2026-03-01',
        renewal: 12,
      );
      final status = rule.subscriptionStatus(today);
      expect(status.state, SubscriptionState.renewsOn);
      expect(status.date, d('2027-03-01'));
      // 79 days ahead: not soon yet.
      expect(status.isSoon(today), isFalse);
      expect(
        rule.subscriptionStatus(d('2026-12-30')).isSoon(d('2026-12-30')),
        isFalse,
      );
      expect(
        rule.subscriptionStatus(d('2026-12-31')).isSoon(d('2026-12-31')),
        isTrue,
      );
      // The day after the renewal, the next one.
      expect(rule.subscriptionStatus(d('2027-03-02')).date, d('2028-03-01'));
    });

    test('gym, stopped at the end: ended after its last payment', () {
      final rule = subscription(
        name: 'Gym',
        day: 3,
        price: 35,
        commitment: '2027-09-03',
        end: '2027-09-03',
      );
      expect(
        rule.subscriptionStatus(today).state,
        SubscriptionState.committedUntil,
      );
      expect(
        rule.subscriptionStatus(d('2027-09-03')).state,
        SubscriptionState.committedUntil,
      );
      // The last payment posted is the one of 3 September 2027.
      expect(rule.dueDatesBetween(d('2027-08-01'), d('2027-12-31')), [
        d('2027-08-03'),
        d('2027-09-03'),
      ]);
      expect(
        rule.subscriptionStatus(d('2027-09-04')).state,
        SubscriptionState.ended,
      );
    });

    test('no commitment date: no commitment', () {
      final rule = subscription(name: 'Netflix', price: 13.49);
      expect(
        rule.subscriptionStatus(today).state,
        SubscriptionState.noCommitment,
      );
      expect(rule.subscriptionStatus(today).isSoon(today), isFalse);
    });

    test('ended wins over a later commitment', () {
      final rule = subscription(
        commitment: '2027-06-12',
        renewal: 12,
        end: '2026-11-12',
      );
      expect(rule.subscriptionStatus(today).state, SubscriptionState.ended);
    });

    test('a commitment ending within 60 days is soon', () {
      final rule = subscription(commitment: '2027-02-10');
      expect(rule.subscriptionStatus(today).isSoon(today), isTrue);
    });
  });

  test('totals: 73.48 € per month, 881.76 € per year', () {
    final rules = [
      subscription(name: 'Phone plan', price: 19.99),
      subscription(name: 'Netflix', day: 5, price: 13.49),
      subscription(
        name: 'Car insurance',
        frequency: RecurrenceFrequency.yearly,
        day: 1,
        month: 3,
        price: 480,
        commitment: '2026-03-01',
        renewal: 12,
      ),
    ];
    final cost = RecurringCost.of(rules, today: today, currency: Currency.eur);
    expect(cost.perYear, eur(881.76));
    expect(cost.perMonth, eur(73.48));
  });

  test('totals of nothing are zero', () {
    final cost = RecurringCost.of(
      const [],
      today: today,
      currency: Currency.eur,
    );
    expect(cost.perYear, Money.zero(Currency.eur));
    expect(cost.perMonth, Money.zero(Currency.eur));
  });

  test('import: subscription when it looks like one or by its envelope', () {
    RecurringCandidate candidate({required bool monthly}) => RecurringCandidate(
      payee: 'Mobile Co',
      payeeKey: 'MOBILE CO',
      entries: const [],
      monthly: monthly,
    );
    final everyMonth = candidate(monthly: true);
    final oneLine = candidate(monthly: false);
    expect(oneLine.looksLikeSubscription, isTrue);
    expect(oneLine.isSubscriptionIn(null), isTrue);
    expect(oneLine.isSubscriptionIn('groceries'), isTrue);
    expect(everyMonth.looksLikeSubscription, isFalse);
    expect(everyMonth.isSubscriptionIn(null), isFalse);
    expect(everyMonth.isSubscriptionIn('groceries'), isFalse);
    for (final icon in ['subscriptions', 'internet', 'phone', 'insurance']) {
      expect(everyMonth.isSubscriptionIn(icon), isTrue, reason: icon);
    }
  });
}
