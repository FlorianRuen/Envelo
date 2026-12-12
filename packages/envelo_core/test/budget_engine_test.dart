import 'package:envelo_core/envelo_core.dart';
import 'package:test/test.dart';

CalendarDate d(String iso) => CalendarDate.parse(iso);
Money eur(num amount) => Money((amount * 100).round(), Currency.eur);

Transaction spend(String id, String date, num amount, String envelope) =>
    Transaction(
      id: id,
      date: d(date),
      amount: eur(amount),
      envelopeId: envelope,
    );

/// The household from the product discussion: two salaries, budget renewed
/// on the 28th, a few envelopes and a Netflix subscription on the 5th.
BudgetData household({
  List<Transaction> transactions = const [],
  List<Allocation> extraAllocations = const [],
  List<IncomeOverride> overrides = const [],
  Set<String> dismissed = const {},
}) {
  final since = d('2026-01-01');
  return BudgetData(
    currency: Currency.eur,
    periodRule: PeriodRule(28),
    envelopes: const [
      Envelope(id: 'rent', name: 'Rent', sortOrder: 0),
      Envelope(id: 'tv', name: 'TV subscriptions', sortOrder: 1),
      Envelope(id: 'food', name: 'Groceries', sortOrder: 2),
      Envelope(id: 'misc', name: 'Misc', sortOrder: 9, isDefault: true),
    ],
    allocations: [
      Allocation(envelopeId: 'rent', from: since, amount: eur(800)),
      Allocation(envelopeId: 'tv', from: since, amount: eur(100)),
      Allocation(envelopeId: 'food', from: since, amount: eur(200)),
      ...extraAllocations,
    ],
    incomes: const [
      Income(id: 'salary-a', label: 'Salary A', payDay: 28),
      Income(id: 'salary-b', label: 'Salary B', payDay: 5),
    ],
    incomeAmounts: [
      IncomeAmount(incomeId: 'salary-a', from: since, amount: eur(2000)),
      IncomeAmount(incomeId: 'salary-b', from: since, amount: eur(1500)),
    ],
    incomeOverrides: overrides,
    recurringRules: [
      RecurringRule(
        id: 'netflix',
        name: 'Netflix',
        envelopeId: 'tv',
        frequency: RecurrenceFrequency.monthly,
        dayOfMonth: 5,
        startDate: since,
        prices: [Effective(since, eur(15.99))],
      ),
    ],
    transactions: transactions,
    dismissedOccurrenceIds: dismissed,
  );
}

EnvelopeSummary envelope(PeriodSummary summary, String id) =>
    summary.envelopes.firstWhere((e) => e.envelope.id == id);

void main() {
  final december = PeriodRule(28)
      .periodContaining(d('2026-12-07')); // Nov 28 – Dec 27.
  final january = PeriodRule(28).next(december); // Dec 28 – Jan 27.

  test('income, allocations and what is left to allocate', () {
    final summary = BudgetEngine.summarize(
      household(),
      december,
      today: d('2026-12-07'),
    );
    expect(summary.income, eur(3500));
    expect(summary.allocated, eur(1100));
    expect(summary.unallocated, eur(2400));
    expect(summary.envelopes.map((e) => e.envelope.id), [
      'rent',
      'tv',
      'food',
      'misc',
    ]);
  });

  test(
    'allocations carry over and spending restarts from zero each period',
    () {
      final data = household(
        transactions: [
          spend('t1', '2026-12-01', 80, 'food'),
          spend('t2', '2026-12-27', 20, 'food'), // Last day of the period.
          spend('t3', '2026-12-28', 30, 'food'), // First day of the next one.
        ],
      );
      final now = BudgetEngine.summarize(
        data,
        december,
        today: d('2026-12-07'),
      );
      final next = BudgetEngine.summarize(
        data,
        january,
        today: d('2026-12-28'),
      );

      expect(envelope(now, 'food').allocated, eur(200));
      expect(envelope(now, 'food').spent, eur(100));
      expect(envelope(next, 'food').allocated, eur(200));
      expect(envelope(next, 'food').spent, eur(30));
    },
  );

  test('a refund gives money back to its envelope', () {
    final data = household(
      transactions: [
        spend('t1', '2026-12-01', 80, 'food'),
        Transaction(
          id: 't2',
          date: d('2026-12-02'),
          amount: eur(15),
          envelopeId: 'food',
          kind: TransactionKind.refund,
        ),
      ],
    );
    final summary = BudgetEngine.summarize(
      data,
      december,
      today: d('2026-12-07'),
    );
    expect(envelope(summary, 'food').spent, eur(65));
    expect(envelope(summary, 'food').available, eur(135));
  });

  test('changing an allocation applies from its period, the past is kept', () {
    final data = household(
      extraAllocations: [
        Allocation(envelopeId: 'food', from: d('2026-12-28'), amount: eur(250)),
      ],
    );
    expect(
      envelope(
        BudgetEngine.summarize(data, december, today: d('2026-12-07')),
        'food',
      ).allocated,
      eur(200),
    );
    expect(
      envelope(
        BudgetEngine.summarize(data, january, today: d('2026-12-28')),
        'food',
      ).allocated,
      eur(250),
    );
  });

  test(
    'the amount actually received replaces the planned one for that period',
    () {
      final data = household(
        overrides: [
          IncomeOverride(
            incomeId: 'salary-a',
            periodStart: december.start,
            amount: eur(2300),
          ),
        ],
      );
      expect(
        BudgetEngine.summarize(data, december, today: d('2026-12-07')).income,
        eur(3800),
      );
      expect(
        BudgetEngine.summarize(data, january, today: d('2026-12-28')).income,
        eur(3500),
      );
    },
  );

  group('recurring operations', () {
    test('unposted occurrences of the period count as upcoming', () {
      final summary = BudgetEngine.summarize(
        household(),
        december,
        today: d('2026-12-01'),
      );
      final tv = envelope(summary, 'tv');
      expect(tv.spent, eur(0));
      expect(tv.upcoming, eur(15.99));
      expect(tv.available, eur(84.01));
    });

    test('once posted they count as spent, not twice', () {
      final data = household();
      final toPost = BudgetEngine.occurrencesToPost(
        data,
        today: d('2026-12-07'),
      );
      final posted = household(transactions: toPost);
      final tv = envelope(
        BudgetEngine.summarize(posted, december, today: d('2026-12-07')),
        'tv',
      );
      expect(tv.spent, eur(15.99));
      expect(tv.upcoming, eur(0));
    });

    test('catch up on every missed due date, and only once', () {
      final toPost = BudgetEngine.occurrencesToPost(
        household(),
        today: d('2026-12-07'),
      );
      expect(toPost.map((t) => t.date), [
        for (var month = 1; month <= 12; month++) CalendarDate(2026, month, 5),
      ]);
      expect(
        BudgetEngine.occurrencesToPost(
          household(transactions: toPost),
          today: d('2026-12-07'),
        ),
        isEmpty,
      );
    });

    test('lists upcoming occurrences of the period by due date', () {
      final upcoming = BudgetEngine.upcomingOccurrences(household(), december);
      expect(upcoming.map((o) => o.dueDate), [d('2026-12-05')]);
      expect(upcoming.single.amount, eur(15.99));
      final posted = household(
        transactions: BudgetEngine.occurrencesToPost(
          household(),
          today: d('2026-12-07'),
        ),
      );
      expect(BudgetEngine.upcomingOccurrences(posted, december), isEmpty);
    });

    test('a deleted occurrence is neither posted again nor upcoming', () {
      final id = EnveloIds.occurrenceId('netflix', d('2026-12-05'));
      final data = household(dismissed: {id});
      expect(
        BudgetEngine.occurrencesToPost(
          data,
          today: d('2026-12-07'),
        ).map((t) => t.id),
        isNot(contains(id)),
      );
      expect(
        envelope(
          BudgetEngine.summarize(data, december, today: d('2026-12-01')),
          'tv',
        ).upcoming,
        eur(0),
      );
    });
  });

  test('envelope status: on track, near limit, overspent', () {
    final data = household(
      transactions: [
        spend('t1', '2026-12-01', 10, 'food'),
        spend('t2', '2026-12-01', 850, 'rent'),
        // 70 € by hand of the 84.01 € free once Netflix is set aside: 83 %.
        spend('t3', '2026-12-01', 70, 'tv'),
      ],
    );
    final summary = BudgetEngine.summarize(
      data,
      december,
      today: d('2026-12-01'),
    );
    expect(envelope(summary, 'food').status, EnvelopeStatus.onTrack);
    expect(envelope(summary, 'tv').status, EnvelopeStatus.nearLimit);
    expect(envelope(summary, 'rent').status, EnvelopeStatus.overspent);
    expect(envelope(summary, 'misc').status, EnvelopeStatus.onTrack);
  });

  test('what an envelope would look like after an expense or a refund', () {
    final summary = BudgetEngine.summarize(
      household(transactions: [spend('t1', '2026-12-01', 158.40, 'food')]),
      december,
      today: d('2026-12-01'),
    );
    final food = envelope(summary, 'food');
    expect(food.available, eur(41.60));

    // Spec 0004: 23.40 € on Groceries leaves 18.20 €, near the limit.
    final after = food.withSpending(eur(23.40));
    expect(after.available, eur(18.20));
    expect(after.status, EnvelopeStatus.nearLimit);
    // 60 € more is 18.40 € over.
    expect(food.withSpending(eur(60)).available, eur(-18.40));
    expect(food.withSpending(eur(60)).status, EnvelopeStatus.overspent);
    // A refund of 12.20 € gives it back: 53.80 € left.
    final refund = Transaction(
      id: 'r',
      date: d('2026-12-02'),
      amount: eur(12.20),
      envelopeId: 'food',
      kind: TransactionKind.refund,
    );
    expect(food.withSpending(refund.spending).available, eur(53.80));
    // Nothing else changes.
    expect(after.allocated, food.allocated);
    expect(after.upcoming, food.upcoming);
  });

  test('an envelope used exactly in full is on track (ADR 0010)', () {
    final data = household(
      transactions: [
        spend('t1', '2026-12-01', 800, 'rent'), // 100 % of 800 €.
        spend('t2', '2026-12-01', 199.99, 'food'), // 1 cent left.
      ],
    );
    final summary = BudgetEngine.summarize(
      data,
      december,
      today: d('2026-12-01'),
    );
    expect(envelope(summary, 'rent').available, eur(0));
    expect(envelope(summary, 'rent').status, EnvelopeStatus.onTrack);
    expect(envelope(summary, 'food').status, EnvelopeStatus.nearLimit);
    // One cent more on rent is overspent.
    expect(
      envelope(summary, 'rent').withSpending(eur(0.01)).status,
      EnvelopeStatus.overspent,
    );
  });

  test('the whole budget has a status, by the rule of one envelope', () {
    PeriodSummary on(List<Transaction> transactions) => BudgetEngine.summarize(
      household(transactions: transactions),
      december,
      today: d('2026-12-01'),
    );
    // 1 100 € allocated, Netflix 15.99 € upcoming: 1 084.01 € free.
    expect(on([]).status, EnvelopeStatus.onTrack);
    expect(on([]).free, eur(1084.01));
    // ADR 0014, on the totals: 867.21 € by hand is 80 % of 1 084.01 €
    // (it was 864.01 € with ADR 0010, Netflix counted as used).
    expect(
      on([spend('t1', '2026-12-01', 867.21, 'rent')]).status,
      EnvelopeStatus.nearLimit,
    );
    expect(
      on([spend('t1', '2026-12-01', 867.20, 'rent')]).status,
      EnvelopeStatus.onTrack,
    );
    // Rent over by 100 €, but 284.01 € left elsewhere: near the limit, not
    // overspent, since money is still available in total.
    expect(
      on([spend('t1', '2026-12-01', 900, 'rent')]).status,
      EnvelopeStatus.nearLimit,
    );
    // 1 100 € spent + 15.99 € upcoming: less than nothing available.
    expect(
      on([spend('t1', '2026-12-01', 1100, 'rent')]).status,
      EnvelopeStatus.overspent,
    );
  });

  test('the whole budget sets aside the planned payments taken too', () {
    // Netflix posted on 5 December: planned, taken. 867.21 € by hand is
    // still the threshold; the status does not move on the day.
    final netflix = Transaction(
      id: EnveloIds.occurrenceId('netflix', d('2026-12-05')),
      date: d('2026-12-05'),
      amount: eur(15.99),
      envelopeId: 'tv',
      recurringRuleId: 'netflix',
    );
    final summary = BudgetEngine.summarize(
      household(
        transactions: [netflix, spend('t1', '2026-12-01', 867.20, 'rent')],
      ),
      december,
      today: d('2026-12-05'),
    );
    expect(summary.plannedTaken, eur(15.99));
    expect(summary.upcoming, eur(0));
    expect(summary.spentByHand, eur(867.20));
    expect(summary.free, eur(1084.01));
    expect(summary.status, EnvelopeStatus.onTrack);
  });

  test('archived envelopes leave later periods but stay in their history', () {
    final data = BudgetData(
      currency: Currency.eur,
      periodRule: PeriodRule.firstOfMonth,
      envelopes: [
        Envelope(id: 'gym', name: 'Gym', archivedOn: d('2026-12-01')),
      ],
      transactions: [spend('t1', '2026-11-10', 50, 'gym')],
    );
    final rule = PeriodRule.firstOfMonth;
    final nov = BudgetEngine.summarize(
      data,
      rule.periodContaining(d('2026-11-10')),
      today: d('2026-12-07'),
    );
    final dec = BudgetEngine.summarize(
      data,
      rule.periodContaining(d('2026-12-07')),
      today: d('2026-12-07'),
    );
    expect(nov.envelopes.single.spent, eur(50));
    expect(dec.envelopes, isEmpty);
  });
}
