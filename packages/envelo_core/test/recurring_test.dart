import 'package:envelo_core/envelo_core.dart';
import 'package:test/test.dart';

CalendarDate d(String iso) => CalendarDate.parse(iso);
Money eur(num amount) => Money((amount * 100).round(), Currency.eur);

RecurringRule monthly({
  int day = 5,
  String start = '2026-01-01',
  String? end,
  List<Effective<Money>>? prices,
}) => RecurringRule(
  id: 'netflix',
  name: 'Netflix',
  envelopeId: 'tv',
  frequency: RecurrenceFrequency.monthly,
  dayOfMonth: day,
  startDate: d(start),
  endDate: end == null ? null : d(end),
  prices: prices ?? [Effective(d(start), eur(15.99))],
);

void main() {
  group('RecurringRule due dates', () {
    test('monthly, within start and end dates', () {
      final rule = monthly(start: '2026-02-10', end: '2026-06-01');
      expect(rule.dueDatesBetween(d('2026-01-01'), d('2026-12-31')), [
        d('2026-03-05'),
        d('2026-04-05'),
        d('2026-05-05'),
      ]);
    });

    test('day 31 falls on the last day of short months', () {
      final rule = monthly(day: 31);
      expect(rule.dueDatesBetween(d('2027-01-01'), d('2027-04-30')), [
        d('2027-01-31'),
        d('2027-02-28'),
        d('2027-03-31'),
        d('2027-04-30'),
      ]);
    });

    test('yearly, including 29 February', () {
      final rule = RecurringRule(
        id: 'prime',
        name: 'Prime',
        envelopeId: 'subs',
        frequency: RecurrenceFrequency.yearly,
        dayOfMonth: 29,
        monthOfYear: 2,
        startDate: d('2026-01-01'),
        prices: [Effective(d('2026-01-01'), eur(69.90))],
      );
      expect(rule.dueDatesBetween(d('2026-01-01'), d('2028-12-31')), [
        d('2026-02-28'),
        d('2027-02-28'),
        d('2028-02-29'),
      ]);
    });

    test('bounds are inclusive', () {
      final rule = monthly();
      expect(rule.dueDatesBetween(d('2026-03-05'), d('2026-03-05')), [
        d('2026-03-05'),
      ]);
      expect(rule.dueDatesBetween(d('2026-03-06'), d('2026-04-04')), isEmpty);
    });
  });

  group('RecurringRule prices', () {
    test(
      'a price change applies from its date, the past keeps the old price',
      () {
        final rule = monthly(
          prices: [
            Effective(d('2026-01-01'), eur(13.49)),
            Effective(d('2026-04-01'), eur(15.99)),
          ],
        );
        final amounts = rule
            .occurrencesBetween(d('2026-02-01'), d('2026-05-31'))
            .map((o) => o.amount);
        expect(amounts, [eur(13.49), eur(13.49), eur(15.99), eur(15.99)]);
      },
    );

    test('per-month prices fall back to the last month entered', () {
      final rule = RecurringRule(
        id: 'power',
        name: 'Electricity',
        envelopeId: 'home',
        frequency: RecurrenceFrequency.monthly,
        dayOfMonth: 10,
        startDate: d('2026-01-01'),
        pricingMode: PricingMode.perMonth,
        prices: [
          Effective(d('2026-01-01'), eur(60)),
          Effective(d('2026-03-01'), eur(45)),
        ],
      );
      final amounts = rule
          .occurrencesBetween(d('2026-01-01'), d('2026-04-30'))
          .map((o) => o.amount);
      expect(amounts, [eur(60), eur(60), eur(45), eur(45)]);
    });
  });

  group('Occurrence ids', () {
    test('are the same on every device and differ per due date', () {
      final a = monthly()
          .occurrencesBetween(d('2026-03-01'), d('2026-04-30'))
          .toList();
      final b = monthly()
          .occurrencesBetween(d('2026-03-01'), d('2026-04-30'))
          .toList();
      expect(a.map((o) => o.transactionId), b.map((o) => o.transactionId));
      expect(a[0].transactionId, isNot(a[1].transactionId));
    });

    test('become a transaction in the rule envelope', () {
      final transaction = monthly()
          .occurrencesBetween(d('2026-03-01'), d('2026-03-31'))
          .single
          .toTransaction();
      expect(transaction.envelopeId, 'tv');
      expect(transaction.date, d('2026-03-05'));
      expect(transaction.amount, eur(15.99));
      expect(transaction.kind, TransactionKind.expense);
      expect(transaction.recurringRuleId, 'netflix');
    });
  });

  test('rejects invalid rules', () {
    expect(() => monthly(day: 0), throwsArgumentError);
    expect(() => monthly(prices: []), throwsArgumentError);
    expect(
      () => monthly(start: '2026-05-01', end: '2026-04-01'),
      throwsArgumentError,
    );
    expect(
      () => RecurringRule(
        id: 'x',
        name: 'x',
        envelopeId: 'x',
        frequency: RecurrenceFrequency.yearly,
        dayOfMonth: 1,
        startDate: d('2026-01-01'),
        prices: [Effective(d('2026-01-01'), eur(1))],
      ),
      throwsArgumentError,
    );
  });
}
