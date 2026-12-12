// Near the limit from spending, planned payments set aside (ADR 0014), and
// an envelope's amount per day (spec 0019, R11), with the examples of the
// ADR and of the spec: periods from the 1st, December 2026.
import 'package:envelo_core/envelo_core.dart';
import 'package:test/test.dart';

CalendarDate d(String iso) => CalendarDate.parse(iso);
Money eur(num amount) => Money((amount * 100).round(), Currency.eur);

final december = BudgetPeriod(d('2026-12-01'), d('2026-12-31'));
final november = BudgetPeriod(d('2026-11-01'), d('2026-11-30'));
final january = BudgetPeriod(d('2027-01-01'), d('2027-01-31'));

RecurringRule monthly(String id, num price, int day, String envelope) =>
    RecurringRule(
      id: id,
      name: id,
      envelopeId: envelope,
      frequency: RecurrenceFrequency.monthly,
      dayOfMonth: day,
      startDate: d('2026-11-01'),
      prices: [Effective(d('2026-11-01'), eur(price))],
    );

Transaction byHand(
  String id,
  String date,
  num amount,
  String envelope, {
  bool refund = false,
}) => Transaction(
  id: id,
  date: d(date),
  amount: eur(amount),
  envelopeId: envelope,
  kind: refund ? TransactionKind.refund : TransactionKind.expense,
);

/// The occurrence of [rule] due on [date], posted: a planned payment taken.
/// [amount] and [envelope] as the person left them, the rule's otherwise.
Transaction taken(
  RecurringRule rule,
  String date, {
  num? amount,
  String? envelope,
}) => Transaction(
  id: EnveloIds.occurrenceId(rule.id, d(date)),
  date: d(date),
  amount: amount == null ? rule.priceOn(d(date)) : eur(amount),
  envelopeId: envelope ?? rule.envelopeId,
  description: rule.name,
  recurringRuleId: rule.id,
);

BudgetData budget({
  required Map<String, num> allocations,
  List<RecurringRule> rules = const [],
  List<Transaction> transactions = const [],
  Set<String> dismissed = const {},
  List<Allocation> extraAllocations = const [],
}) => BudgetData(
  currency: Currency.eur,
  periodRule: PeriodRule.firstOfMonth,
  envelopes: [
    for (final (i, id) in allocations.keys.indexed)
      Envelope(id: id, name: id, sortOrder: i),
  ],
  allocations: [
    for (final MapEntry(:key, :value) in allocations.entries)
      Allocation(envelopeId: key, from: d('2026-01-01'), amount: eur(value)),
    ...extraAllocations,
  ],
  transactions: transactions,
  recurringRules: rules,
  dismissedOccurrenceIds: dismissed,
);

EnvelopeSummary envelopeOf(
  BudgetData data,
  String id, {
  String today = '2026-12-12',
  BudgetPeriod? period,
}) => BudgetEngine.summarize(
  data,
  period ?? december,
  today: d(today),
).envelopes.singleWhere((e) => e.envelope.id == id);

final insurance = monthly('insurance', 55.30, 20, 'car');

/// Car, 60 € a period, the car insurance (55.30 €) on the 20th.
BudgetData car({
  num allocation = 60,
  List<Transaction> transactions = const [],
  Set<String> dismissed = const {},
}) => budget(
  allocations: {'car': allocation, 'misc': 0},
  rules: [insurance],
  transactions: transactions,
  dismissed: dismissed,
);

void main() {
  group("ADR 0014's examples (AC1)", () {
    test('Car: nothing spent, the insurance to come: on track', () {
      final car0 = envelopeOf(car(), 'car');
      expect(car0.allocated, eur(60));
      expect(car0.plannedTaken, eur(0));
      expect(car0.upcoming, eur(55.30));
      expect(car0.planned, eur(55.30));
      expect(car0.spentByHand, eur(0));
      expect(car0.free, eur(4.70));
      expect(car0.available, eur(4.70));
      expect(car0.status, EnvelopeStatus.onTrack);
    });

    test('Car, 4.00 € of parking: near the limit (85 % of 4.70 €)', () {
      final s = envelopeOf(
        car(transactions: [byHand('parking', '2026-12-12', 4, 'car')]),
        'car',
      );
      expect(s.spentByHand, eur(4));
      expect(s.free, eur(4.70));
      expect(s.available, eur(0.70));
      expect(s.status, EnvelopeStatus.nearLimit);
    });

    test('Car, 5.00 € of parking: overspent, 0.30 € over', () {
      final s = envelopeOf(
        car(transactions: [byHand('parking', '2026-12-12', 5, 'car')]),
        'car',
      );
      expect(s.available, eur(-0.30));
      expect(s.status, EnvelopeStatus.overspent);
    });

    test('Car on the 21st, the insurance taken: on track', () {
      final s = envelopeOf(
        car(transactions: [taken(insurance, '2026-12-20')]),
        'car',
        today: '2026-12-21',
      );
      expect(s.spent, eur(55.30));
      expect(s.plannedTaken, eur(55.30));
      expect(s.upcoming, eur(0));
      expect(s.spentByHand, eur(0));
      expect(s.free, eur(4.70));
      expect(s.available, eur(4.70));
      expect(s.status, EnvelopeStatus.onTrack);
    });

    test('Subscriptions: one taken, two to come: on track', () {
      final video = monthly('video', 13.49, 5, 'subs');
      final data = budget(
        allocations: {'subs': 45},
        rules: [
          video,
          monthly('music', 10.99, 20, 'subs'),
          monthly('phone', 15.99, 25, 'subs'),
        ],
        transactions: [taken(video, '2026-12-05')],
      );
      final s = envelopeOf(data, 'subs');
      expect(s.plannedTaken, eur(13.49));
      expect(s.upcoming, eur(26.98));
      expect(s.free, eur(4.53));
      expect(s.available, eur(4.53));
      expect(s.status, EnvelopeStatus.onTrack);
    });

    test('Rent taken in full: on track, nothing left', () {
      final rent = monthly('rent', 850, 1, 'rent');
      final s = envelopeOf(
        budget(
          allocations: {'rent': 850},
          rules: [rent],
          transactions: [taken(rent, '2026-12-01')],
        ),
        'rent',
      );
      expect(s.free, eur(0));
      expect(s.available, eur(0));
      expect(s.status, EnvelopeStatus.onTrack);
    });

    test('Groceries, 278.40 € of 320.00 €: near the limit (87 %)', () {
      final s = envelopeOf(
        budget(
          allocations: {'food': 320},
          transactions: [byHand('market', '2026-12-03', 278.40, 'food')],
        ),
        'food',
      );
      expect(s.free, eur(320));
      expect(s.available, eur(41.60));
      expect(s.status, EnvelopeStatus.nearLimit);
    });

    test('Outings, 172.50 € of 150.00 €: overspent', () {
      final s = envelopeOf(
        budget(
          allocations: {'out': 150},
          transactions: [byHand('bar', '2026-12-04', 172.50, 'out')],
        ),
        'out',
      );
      expect(s.available, eur(-22.50));
      expect(s.status, EnvelopeStatus.overspent);
    });
  });

  group("ADR 0014's edge cases (AC1)", () {
    final netflix = monthly('netflix', 13.49, 5, 'tv');

    test('planned payments take it all: on track, then the first cent '
        'by hand is overspent', () {
      BudgetData streaming([List<Transaction> more = const []]) => budget(
        allocations: {'tv': 13.49},
        rules: [netflix],
        transactions: [taken(netflix, '2026-12-05'), ...more],
      );
      final s = envelopeOf(streaming(), 'tv');
      expect(s.free, eur(0));
      expect(s.status, EnvelopeStatus.onTrack);
      final rental = envelopeOf(
        streaming([byHand('rental', '2026-12-10', 2.99, 'tv')]),
        'tv',
      );
      expect(rental.status, EnvelopeStatus.overspent);
      expect(rental.available, eur(-2.99));
      // Before Netflix is taken, the same.
      final before = envelopeOf(
        budget(allocations: {'tv': 13.49}, rules: [netflix]),
        'tv',
        today: '2026-12-02',
      );
      expect(before.status, EnvelopeStatus.onTrack);
    });

    test('planned payments above the allocation: overspent before they are '
        'taken', () {
      final s = envelopeOf(car(allocation: 50), 'car');
      expect(s.free, eur(-5.30));
      expect(s.available, eur(-5.30));
      expect(s.status, EnvelopeStatus.overspent);
    });

    test('exactly nothing left, whatever the mix: on track', () {
      final s = envelopeOf(
        car(transactions: [byHand('parking', '2026-12-12', 4.70, 'car')]),
        'car',
      );
      expect(s.available, eur(0));
      expect(s.status, EnvelopeStatus.onTrack);
    });

    test('allocation 0 €: never near the limit', () {
      BudgetData gifts(List<Transaction> transactions, [bool rule = false]) =>
          budget(
            allocations: {'gifts': 0},
            rules: [if (rule) monthly('card', 5, 20, 'gifts')],
            transactions: transactions,
          );
      expect(envelopeOf(gifts([]), 'gifts').status, EnvelopeStatus.onTrack);
      expect(
        envelopeOf(
          gifts([byHand('toy', '2026-12-03', 12, 'gifts')]),
          'gifts',
        ).status,
        EnvelopeStatus.overspent,
      );
      expect(
        envelopeOf(gifts([], true), 'gifts').status,
        EnvelopeStatus.overspent,
      );
      // Refunds only: spent below zero.
      final refunds = envelopeOf(
        gifts([byHand('back', '2026-12-03', 8, 'gifts', refund: true)]),
        'gifts',
      );
      expect(refunds.spent, eur(-8));
      expect(refunds.status, EnvelopeStatus.onTrack);
    });

    test('refunds larger than spending by hand: on track', () {
      final s = envelopeOf(
        car(
          transactions: [
            byHand('parking', '2026-12-02', 3, 'car'),
            byHand('back', '2026-12-03', 10, 'car', refund: true),
          ],
        ),
        'car',
      );
      expect(s.spentByHand, eur(-7));
      expect(s.available, eur(11.70));
      expect(s.status, EnvelopeStatus.onTrack);
    });

    test('exactly 80 %: near the limit; one cent less: on track', () {
      BudgetData groceries(num spent) => budget(
        allocations: {'food': 320},
        transactions: [byHand('market', '2026-12-03', spent, 'food')],
      );
      expect(
        envelopeOf(groceries(256), 'food').status,
        EnvelopeStatus.nearLimit,
      );
      expect(
        envelopeOf(groceries(255.99), 'food').status,
        EnvelopeStatus.onTrack,
      );
    });

    test('a taken payment edited by the person stays planned', () {
      final s = envelopeOf(
        car(transactions: [taken(insurance, '2026-12-20', amount: 57.80)]),
        'car',
        today: '2026-12-21',
      );
      expect(s.plannedTaken, eur(57.80));
      expect(s.spentByHand, eur(0));
      expect(s.free, eur(2.20));
      expect(s.status, EnvelopeStatus.onTrack);
    });

    test('moved to another envelope: planned in the envelope it is in', () {
      final data = car(
        transactions: [taken(insurance, '2026-12-20', envelope: 'misc')],
      );
      final carNow = envelopeOf(data, 'car', today: '2026-12-21');
      expect(carNow.planned, eur(0));
      expect(carNow.free, eur(60));
      final misc = envelopeOf(data, 'misc', today: '2026-12-21');
      expect(misc.plannedTaken, eur(55.30));
      expect(misc.spentByHand, eur(0));
      expect(misc.status, EnvelopeStatus.overspent);
    });

    test('deleted: no longer planned, nor to come', () {
      final s = envelopeOf(
        car(dismissed: {EnveloIds.occurrenceId('insurance', d('2026-12-20'))}),
        'car',
        today: '2026-12-21',
      );
      expect(s.planned, eur(0));
      expect(s.free, eur(60));
      expect(s.status, EnvelopeStatus.onTrack);
    });

    test('an expense entered by hand for a bill is spent by hand', () {
      final s = envelopeOf(
        car(transactions: [byHand('insurer', '2026-12-12', 55.30, 'car')]),
        'car',
      );
      expect(s.spentByHand, eur(55.30));
      expect(s.plannedTaken, eur(0));
      // The rule's occurrence is still to come: Envelo does not guess links.
      expect(s.upcoming, eur(55.30));
      expect(s.status, EnvelopeStatus.overspent);
    });

    test('an allocation changed during the period applies to all of it', () {
      final data = budget(
        allocations: {'car': 60},
        rules: [insurance],
        transactions: [byHand('parking', '2026-12-02', 4, 'car')],
        extraAllocations: [
          Allocation(envelopeId: 'car', from: d('2026-12-15'), amount: eur(80)),
        ],
      );
      final s = envelopeOf(data, 'car');
      expect(s.free, eur(24.70));
      expect(s.status, EnvelopeStatus.onTrack);
    });

    test('past and future periods: the same rule', () {
      // November, every payment taken; January, every payment to come.
      final data = car(
        transactions: [
          taken(insurance, '2026-11-20'),
          byHand('parking', '2026-11-12', 4, 'car'),
        ],
      );
      final past = envelopeOf(data, 'car', period: november);
      expect(past.plannedTaken, eur(55.30));
      expect(past.upcoming, eur(0));
      expect(past.status, EnvelopeStatus.nearLimit);
      final future = envelopeOf(data, 'car', period: january);
      expect(future.plannedTaken, eur(0));
      expect(future.upcoming, eur(55.30));
      expect(future.status, EnvelopeStatus.onTrack);
    });

    test('what an expense being typed would do: spending by hand', () {
      final s = envelopeOf(car(), 'car');
      expect(s.withSpending(eur(4)).status, EnvelopeStatus.nearLimit);
      expect(s.withSpending(eur(4)).plannedTaken, s.plannedTaken);
      expect(s.withSpending(eur(3.75)).status, EnvelopeStatus.onTrack);
      expect(s.withSpending(eur(5)).status, EnvelopeStatus.overspent);
    });

    test('a summary built without planned payments taken counts all of '
        'spent as by hand', () {
      final s = EnvelopeSummary(
        envelope: const Envelope(id: 'x', name: 'x'),
        allocated: eur(100),
        spent: eur(80),
        upcoming: eur(0),
      );
      expect(s.plannedTaken, eur(0));
      expect(s.spentByHand, eur(80));
      expect(s.status, EnvelopeStatus.nearLimit);
    });
  });

  group('Car through December (AC2)', () {
    test('without parking, on track all month, the 21st included', () {
      for (final day in ['2026-12-01', '2026-12-19', '2026-12-20']) {
        expect(
          envelopeOf(car(), 'car', today: day).status,
          EnvelopeStatus.onTrack,
          reason: day,
        );
      }
      final posted = car(transactions: [taken(insurance, '2026-12-20')]);
      for (final day in ['2026-12-20', '2026-12-21', '2026-12-31']) {
        expect(
          envelopeOf(posted, 'car', today: day).status,
          EnvelopeStatus.onTrack,
          reason: day,
        );
      }
    });

    test('with 4.00 € of parking: near the limit before and after the '
        'insurance is taken, 0.70 € left', () {
      final parking = byHand('parking', '2026-12-12', 4, 'car');
      final before = envelopeOf(
        car(transactions: [parking]),
        'car',
        today: '2026-12-19',
      );
      final after = envelopeOf(
        car(transactions: [parking, taken(insurance, '2026-12-20')]),
        'car',
        today: '2026-12-21',
      );
      expect(before.status, EnvelopeStatus.nearLimit);
      expect(after.status, EnvelopeStatus.nearLimit);
      expect(before.available, eur(0.70));
      expect(after.available, eur(0.70));
      expect(after.spent, eur(59.30));
      expect(after.upcoming, eur(0));
    });

    test('with 5.00 € of parking: 0.30 € over on the 21st', () {
      final s = envelopeOf(
        car(
          transactions: [
            byHand('parking', '2026-12-12', 5, 'car'),
            taken(insurance, '2026-12-20'),
          ],
        ),
        'car',
        today: '2026-12-21',
      );
      expect(s.spent, eur(60.30));
      expect(s.available, eur(-0.30));
      expect(s.status, EnvelopeStatus.overspent);
    });
  });

  group('the whole budget on the totals (AC1)', () {
    test("spec 0019's demo budget: near the limit, 84.73 € available", () {
      final rent = monthly('rent', 850, 1, 'rent');
      final video = monthly('video', 13.49, 5, 'subs');
      final data = BudgetData(
        currency: Currency.eur,
        periodRule: PeriodRule.firstOfMonth,
        envelopes: const [
          Envelope(id: 'rent', name: 'Rent', sortOrder: 0),
          Envelope(id: 'food', name: 'Groceries', sortOrder: 1),
          Envelope(id: 'out', name: 'Outings', sortOrder: 2),
          Envelope(id: 'subs', name: 'Subscriptions', sortOrder: 3),
          Envelope(id: 'misc', name: 'Misc', sortOrder: 4, isDefault: true),
        ],
        allocations: [
          for (final (id, amount) in [
            ('rent', 850),
            ('food', 320),
            ('out', 150),
            ('subs', 45),
            ('misc', 80),
          ])
            Allocation(
              envelopeId: id,
              from: d('2026-01-01'),
              amount: eur(amount),
            ),
        ],
        recurringRules: [
          rent,
          video,
          monthly('music', 10.99, 20, 'subs'),
          monthly('phone', 15.99, 25, 'subs'),
        ],
        transactions: [
          // November's, posted, so that only December counts.
          for (final rule in ['rent', 'video', 'music', 'phone'])
            Transaction(
              id: EnveloIds.occurrenceId(rule, d('2026-11-01')),
              date: d('2026-11-01'),
              amount: eur(1),
              envelopeId: 'misc',
              recurringRuleId: rule,
            ),
          taken(rent, '2026-12-01'),
          taken(video, '2026-12-05'),
          byHand('market', '2026-12-03', 278.40, 'food'),
          byHand('bar', '2026-12-04', 172.50, 'out'),
          byHand('stamps', '2026-12-06', 18.90, 'misc'),
        ],
      );
      final summary = BudgetEngine.summarize(
        data,
        december,
        today: d('2026-12-12'),
      );
      expect(summary.allocated, eur(1445));
      expect(summary.spent, eur(1333.29));
      expect(summary.upcoming, eur(26.98));
      expect(summary.available, eur(84.73));
      expect(summary.spentByHand, eur(469.80));
      expect(summary.free, eur(554.53));
      expect(summary.status, EnvelopeStatus.nearLimit);
      expect(
        summary.envelopes.map((e) => (e.envelope.name, e.available, e.status)),
        [
          ('Rent', eur(0), EnvelopeStatus.onTrack),
          ('Groceries', eur(41.60), EnvelopeStatus.nearLimit),
          ('Outings', eur(-22.50), EnvelopeStatus.overspent),
          ('Subscriptions', eur(4.53), EnvelopeStatus.onTrack),
          ('Misc', eur(61.10), EnvelopeStatus.onTrack),
        ],
      );
    });
  });

  group("an envelope's amount per day (spec 0019, R11; AC3)", () {
    BudgetData groceries(num spent) => budget(
      allocations: {'food': 320},
      transactions: [byHand('market', '2026-12-03', spent, 'food')],
    );

    test('Groceries on 12 December: 41.60 € for 20 days, 2.08 € a day', () {
      final daily = envelopeOf(
        groceries(278.40),
        'food',
      ).dailyAmount(december, d('2026-12-12'))!;
      expect(daily.left, eur(41.60));
      expect(daily.days, 20);
      expect(daily.perDay, eur(2.08));
    });

    test('rounded down to the cent: Car, 4.70 € for 20 days, 0.23 €', () {
      final daily = envelopeOf(
        car(),
        'car',
      ).dailyAmount(december, d('2026-12-12'))!;
      expect(daily.left, eur(4.70));
      expect(daily.perDay, eur(0.23));
    });

    test('on the last day, the whole of what is left', () {
      final daily = envelopeOf(
        groceries(307.70),
        'food',
        today: '2026-12-31',
      ).dailyAmount(december, d('2026-12-31'))!;
      expect(daily.days, 1);
      expect(daily.left, eur(12.30));
      expect(daily.perDay, eur(12.30));
    });

    test('none outside the current period', () {
      final s = envelopeOf(groceries(100), 'food', period: november);
      expect(s.dailyAmount(november, d('2026-12-12')), isNull);
      final next = envelopeOf(groceries(100), 'food', period: january);
      expect(next.dailyAmount(january, d('2026-12-12')), isNull);
    });

    test('none with nothing left, overspent, or under 0.01 € a day', () {
      expect(
        envelopeOf(
          groceries(320),
          'food',
        ).dailyAmount(december, d('2026-12-12')),
        isNull,
      );
      expect(
        envelopeOf(
          groceries(330),
          'food',
        ).dailyAmount(december, d('2026-12-12')),
        isNull,
      );
      // 0.15 € left for 20 days.
      expect(
        envelopeOf(
          groceries(319.85),
          'food',
        ).dailyAmount(december, d('2026-12-12')),
        isNull,
      );
      // 0.20 € for 20 days is 0.01 € a day.
      expect(
        envelopeOf(
          groceries(319.80),
          'food',
        ).dailyAmount(december, d('2026-12-12'))!.perDay,
        eur(0.01),
      );
    });

    test('a period that is not a calendar month counts to its last day', () {
      final period = BudgetPeriod(d('2026-11-25'), d('2026-12-24'));
      final data = BudgetData(
        currency: Currency.eur,
        periodRule: PeriodRule(25),
        envelopes: const [Envelope(id: 'food', name: 'Groceries')],
        allocations: [
          Allocation(
            envelopeId: 'food',
            from: d('2026-01-01'),
            amount: eur(130),
          ),
        ],
      );
      final daily = BudgetEngine.summarize(
        data,
        period,
        today: d('2026-12-12'),
      ).envelopes.single.dailyAmount(period, d('2026-12-12'))!;
      expect(daily.days, 13);
      expect(daily.perDay, eur(10));
    });
  });
}
