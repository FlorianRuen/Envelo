import 'package:envelo_core/envelo_core.dart';
import 'package:test/test.dart';

CalendarDate d(String iso) => CalendarDate.parse(iso);
Money eur(num amount) => Money((amount * 100).round(), Currency.eur);

var _ids = 0;

Transaction spend(String date, num amount, String envelope) => Transaction(
  id: 't${_ids++}',
  date: d(date),
  amount: eur(amount.abs()),
  envelopeId: envelope,
  kind: amount < 0 ? TransactionKind.refund : TransactionKind.expense,
);

const rent = Envelope(id: 'rent', name: 'Rent', sortOrder: 0);
const groceries = Envelope(id: 'food', name: 'Groceries', sortOrder: 1);
const outings = Envelope(id: 'out', name: 'Outings', sortOrder: 2);
const car = Envelope(id: 'car', name: 'Car', sortOrder: 3);
const misc = Envelope(id: 'misc', name: 'Misc', sortOrder: 9, isDefault: true);

/// The examples of spec 0013: periods from the 1st, a budget started in
/// July 2026, seen on 12 December 2026.
BudgetData example({
  List<Envelope> envelopes = const [rent, groceries, outings, car, misc],
  List<Allocation> extraAllocations = const [],
  List<Transaction> extraTransactions = const [],
  String since = '2026-07-01',
}) {
  final start = d(since);
  final months = {
    // month: (total spent, groceries, outings)
    7: (1380.00, 380.20, 160),
    8: (1650.00, 445.60, 190),
    9: (1320.00, 412.10, 175),
    10: (1410.00, 398.00, 182),
    11: (1250.00, 390.10, 168),
  };
  final transactions = <Transaction>[];
  for (final MapEntry(key: month, value: (total, food, out))
      in months.entries) {
    final day = '2026-${month.toString().padLeft(2, '0')}';
    transactions
      ..add(spend('$day-03', 850, 'rent'))
      ..add(spend('$day-10', food, 'food'))
      ..add(spend('$day-20', out, 'out'));
    // Whatever is left to reach the month's total: a car repair in August,
    // refunds in Misc otherwise (a refund larger than the envelope's
    // spending, spec 0013, Edge cases).
    final rest = ((total - 850 - food - out) * 100).round() / 100;
    transactions.add(spend('$day-25', rest, month == 8 ? 'car' : 'misc'));
  }
  transactions
    ..add(spend('2026-12-03', 850, 'rent'))
    ..add(spend('2026-12-05', 278.40, 'food'))
    ..add(spend('2026-12-06', 81.60, 'out'))
    ..addAll(extraTransactions);
  return BudgetData(
    currency: Currency.eur,
    periodRule: PeriodRule.firstOfMonth,
    envelopes: envelopes,
    allocations: [
      Allocation(envelopeId: 'rent', from: start, amount: eur(850)),
      Allocation(envelopeId: 'food', from: start, amount: eur(400)),
      if (d('2026-11-01') > start)
        Allocation(envelopeId: 'food', from: d('2026-11-01'), amount: eur(420)),
      Allocation(envelopeId: 'out', from: start, amount: eur(150)),
      Allocation(envelopeId: 'car', from: start, amount: eur(300)),
      Allocation(envelopeId: 'misc', from: start, amount: eur(0)),
      ...extraAllocations,
    ],
    incomes: const [Income(id: 'salary', label: 'Salary')],
    incomeAmounts: [
      IncomeAmount(incomeId: 'salary', from: start, amount: eur(2400)),
    ],
    transactions: [
      for (final t in transactions)
        if (t.date >= start) t,
    ],
  );
}

final today = d('2026-12-12');

void main() {
  group('six periods (spec 0013, first example)', () {
    final history = BudgetHistory.of(example(), today: today, count: 6);

    test('six periods, July to December, the last one current', () {
      expect(
        [for (final p in history.periods) p.period.start.month],
        [7, 8, 9, 10, 11, 12],
      );
      expect(history.current.isCurrent, isTrue);
      expect(history.current.period.start, d('2026-12-01'));
      expect(history.finished, hasLength(5));
    });

    test('spending and income of each period, none over the income', () {
      expect(
        [for (final p in history.periods) p.spent],
        [eur(1380), eur(1650), eur(1320), eur(1410), eur(1250), eur(1210)],
      );
      expect(history.periods.every((p) => p.income == eur(2400)), isTrue);
      expect(history.periods.any((p) => p.isOverIncome), isFalse);
    });

    test('averages over the finished periods: 1,402 € and 2,400 €', () {
      expect(history.averageSpent, eur(1402));
      expect(history.averageIncome, eur(2400));
    });

    test('December by envelope: 70, 23 and 6 %, largest first', () {
      final shares = history.current.byEnvelope;
      expect([for (final s in shares) s.envelope.id], ['rent', 'food', 'out']);
      expect(
        [for (final s in shares) s.spent],
        [eur(850), eur(278.40), eur(81.60)],
      );
      expect([for (final s in shares) s.percent], [70, 23, 6]);
      expect(shares[1].allocated, eur(420));
      expect(shares.any((s) => s.isOver), isFalse);
    });

    test('the largest amount sets the scale', () {
      expect(history.largest, eur(2400));
    });
  });

  group('averages (spec 0013, second example)', () {
    final averages = BudgetHistory.of(
      example(),
      today: today,
      count: 6,
    ).averages;

    test('Outings is first, 25 € over its allocation', () {
      final first = averages.first;
      expect(first.envelope.id, 'out');
      expect(first.average, eur(175));
      expect(first.allocated, eur(150));
      expect(first.difference, eur(25));
    });

    test('Groceries: 405.20 € on average, 420 € allocated', () {
      final food = averages.firstWhere((a) => a.envelope.id == 'food');
      expect(food.average, eur(405.20));
      expect(food.allocated, eur(420));
      expect(food.difference, eur(-14.80));
    });

    test('sorted by average minus allocation, largest first', () {
      expect(
        [for (final a in averages) a.envelope.id],
        ['out', 'rent', 'misc', 'food', 'car'],
      );
      // Misc only had refunds: its spending counts as 0.
      expect(averages[2].average, eur(0));
    });
  });

  test('an envelope: its six periods against its allocation', () {
    final history = BudgetHistory.of(example(), today: today, count: 6);
    final bars = history.envelope('food');
    expect(bars, hasLength(6));
    expect(
      [for (final b in bars) b.spent],
      [
        eur(380.20),
        eur(445.60),
        eur(412.10),
        eur(398.00),
        eur(390.10),
        eur(278.40),
      ],
    );
    expect(
      [for (final b in bars) b.allocated],
      [eur(400), eur(400), eur(400), eur(400), eur(420), eur(420)],
    );
    expect(
      [for (final b in bars) b.isCurrent],
      [false, false, false, false, false, true],
    );
  });

  test('12 periods of a budget started in July: six periods', () {
    final history = BudgetHistory.of(example(), today: today, count: 12);
    expect(history.periods, hasLength(6));
    expect(history.periods.first.period.start, d('2026-07-01'));
  });

  test('a budget started 3 periods ago has 3 periods', () {
    final history = BudgetHistory.of(
      example(since: '2026-10-01'),
      today: today,
      count: 6,
    );
    expect(
      [for (final p in history.periods) p.period.start.month],
      [10, 11, 12],
    );
    expect(history.averageSpent, eur(1330)); // (1,410 + 1,250) ÷ 2
  });

  test('only the current period: no average', () {
    final history = BudgetHistory.of(
      example(since: '2026-12-01'),
      today: today,
      count: 6,
    );
    expect(history.periods, hasLength(1));
    expect(history.finished, isEmpty);
    expect(history.averageSpent, isNull);
    expect(history.averageIncome, isNull);
    expect(history.averages, isEmpty);
    expect(history.current.byEnvelope, hasLength(3));
  });

  test('a budget with no allocation nor income: the current period', () {
    final history = BudgetHistory.of(
      BudgetData(currency: Currency.eur, periodRule: PeriodRule.firstOfMonth),
      today: today,
      count: 12,
    );
    expect(history.periods, hasLength(1));
    expect(history.current.spent, eur(0));
    expect(history.current.byEnvelope, isEmpty);
  });

  test('a refund larger than the spending: 0 for the envelope, counted '
      'in the period', () {
    final history = BudgetHistory.of(example(), today: today, count: 6);
    final july = history.periods.first;
    expect(july.envelope('misc')!.spent, eur(0));
    // 850 + 380.20 + 160 − 10.20 of refund.
    expect(july.spent, eur(1380));
  });

  test('over the income, and no income line without income', () {
    final over = BudgetHistory.of(
      example(extraTransactions: [spend('2026-11-15', 1200, 'car')]),
      today: today,
      count: 6,
    );
    expect(over.periods[4].spent, eur(2450));
    expect(over.periods[4].isOverIncome, isTrue);

    final data = example();
    final noIncome = BudgetHistory.of(
      BudgetData(
        currency: data.currency,
        periodRule: data.periodRule,
        envelopes: data.envelopes,
        allocations: data.allocations,
        transactions: data.transactions,
      ),
      today: today,
      count: 6,
    );
    expect(noIncome.current.income, eur(0));
    expect(noIncome.current.isOverIncome, isFalse);
  });

  test('an envelope created mid-range starts at its first period', () {
    const gifts = Envelope(id: 'gifts', name: 'Gifts', sortOrder: 4);
    final history = BudgetHistory.of(
      example(
        envelopes: [rent, groceries, outings, car, gifts, misc],
        extraAllocations: [
          Allocation(
            envelopeId: 'gifts',
            from: d('2026-10-01'),
            amount: eur(100),
          ),
        ],
        extraTransactions: [
          spend('2026-10-12', 60, 'gifts'),
          spend('2026-11-12', 90, 'gifts'),
        ],
      ),
      today: today,
      count: 6,
    );
    final bars = history.envelope('gifts');
    expect([for (final b in bars) b.period.start.month], [10, 11, 12]);
    final average = history.averages.firstWhere(
      (a) => a.envelope.id == 'gifts',
    );
    // Over October and November only.
    expect(average.average, eur(75));
  });

  test('an archived envelope: in BY ENVELOPE where it spent, not in '
      'AVERAGES', () {
    final archivedCar = Envelope(
      id: 'car',
      name: 'Car',
      sortOrder: 3,
      archivedOn: d('2026-10-01'),
    );
    final history = BudgetHistory.of(
      example(envelopes: [rent, groceries, outings, archivedCar, misc]),
      today: today,
      count: 6,
    );
    final august = history.periods[1].byEnvelope;
    expect(august.map((s) => s.envelope.id), contains('car'));
    expect(history.averages.map((a) => a.envelope.id), isNot(contains('car')));
  });

  test('averages round half up to the cent', () {
    const one = Envelope(id: 'one', name: 'One');
    final history = BudgetHistory.of(
      BudgetData(
        currency: Currency.eur,
        periodRule: PeriodRule.firstOfMonth,
        envelopes: const [one],
        allocations: [
          Allocation(envelopeId: 'one', from: d('2026-10-01'), amount: eur(1)),
        ],
        transactions: [
          spend('2026-10-02', 0.01, 'one'),
          spend('2026-11-02', 0.02, 'one'),
        ],
      ),
      today: today,
      count: 6,
    );
    // (0.01 + 0.02) ÷ 2 = 0.015, rounded half up.
    expect(history.averageSpent, eur(0.02));
    expect(history.averages.single.average, eur(0.02));
  });

  test('shares round down', () {
    const a = Envelope(id: 'a', name: 'A', sortOrder: 0);
    const b = Envelope(id: 'b', name: 'B', sortOrder: 1);
    final history = BudgetHistory.of(
      BudgetData(
        currency: Currency.eur,
        periodRule: PeriodRule.firstOfMonth,
        envelopes: const [a, b],
        transactions: [
          spend('2026-12-02', 2, 'a'),
          spend('2026-12-02', 1, 'b'),
        ],
      ),
      today: today,
      count: 6,
    );
    expect([for (final s in history.current.byEnvelope) s.percent], [66, 33]);
  });

  test('periods follow the period rule (from the 28th)', () {
    final data = example();
    final history = BudgetHistory.of(
      BudgetData(
        currency: data.currency,
        periodRule: PeriodRule(28),
        envelopes: data.envelopes,
        allocations: data.allocations,
        incomes: data.incomes,
        incomeAmounts: data.incomeAmounts,
        transactions: data.transactions,
      ),
      today: today,
      count: 3,
    );
    expect(
      [for (final p in history.periods) p.period.start],
      [d('2026-09-28'), d('2026-10-28'), d('2026-11-28')],
    );
  });

  test('a count below one is refused', () {
    expect(
      () => BudgetHistory.of(example(), today: today, count: 0),
      throwsArgumentError,
    );
  });
}
