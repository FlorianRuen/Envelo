// Recurring kinds and instalment plans (spec 0018), with the spec's
// examples.
import 'package:envelo_core/envelo_core.dart';
import 'package:test/test.dart';

CalendarDate d(String iso) => CalendarDate.parse(iso);
Money eur(num amount) => Money((amount * 100).round(), Currency.eur);

/// An instalment plan saved as the editor saves it: [total] in [count]
/// from [first].
RecurringRule plan(
  String name,
  num total,
  int count,
  String first, {
  String envelope = 'misc',
}) {
  final split = InstalmentPlan.split(
    total: eur(total),
    count: count,
    firstPayment: d(first),
  );
  return RecurringRule(
    id: name.toLowerCase(),
    name: name,
    envelopeId: envelope,
    kind: RecurringKind.instalments,
    frequency: RecurrenceFrequency.monthly,
    dayOfMonth: split.dayOfMonth,
    startDate: split.firstPayment,
    endDate: split.lastPayment,
    prices: split.prices,
  );
}

RecurringRule rule(
  String name,
  num price,
  int day, {
  RecurringKind kind = RecurringKind.directDebit,
  RecurrenceFrequency frequency = RecurrenceFrequency.monthly,
  int? month,
  String start = '2026-01-01',
  String? end,
  String? commitment,
  int? renewal,
  String envelope = 'misc',
}) => RecurringRule(
  id: name.toLowerCase(),
  name: name,
  envelopeId: envelope,
  kind: kind,
  frequency: frequency,
  dayOfMonth: day,
  monthOfYear: month,
  startDate: d(start),
  endDate: end == null ? null : d(end),
  prices: [Effective(d(start), eur(price))],
  commitmentEnd: commitment == null ? null : d(commitment),
  renewalMonths: renewal,
);

Transaction posted(RecurringRule rule, String due, {num? amount}) =>
    Transaction(
      id: EnveloIds.occurrenceId(rule.id, d(due)),
      date: d(due),
      amount: amount == null ? rule.priceOn(d(due)) : eur(amount),
      envelopeId: rule.envelopeId,
      description: rule.name,
      recurringRuleId: rule.id,
    );

void main() {
  final today = d('2026-12-12');

  group('the kinds (R1, R6)', () {
    test('a recurring payment is a direct debit by default', () {
      final rent = rule('Rent', 850, 1);
      expect(rent.kind, RecurringKind.directDebit);
      expect(rent.isSubscription, isFalse);
      expect(rent.isInstalments, isFalse);
      expect(InstalmentPlan.of(rent), isNull);
      expect(
        rule(
          'Netflix',
          13.49,
          5,
          kind: RecurringKind.subscription,
        ).isSubscription,
        isTrue,
      );
    });

    test('an instalment plan is monthly, ends, and has 2 payments or more', () {
      RecurringRule instalments({
        RecurrenceFrequency frequency = RecurrenceFrequency.monthly,
        String? end = '2027-02-08',
      }) => rule(
        'Washing machine',
        100,
        8,
        kind: RecurringKind.instalments,
        frequency: frequency,
        month: 11,
        start: '2026-11-08',
        end: end,
      );
      expect(instalments().isInstalments, isTrue);
      expect(
        () => instalments(frequency: RecurrenceFrequency.yearly),
        throwsArgumentError,
      );
      expect(() => instalments(end: null), throwsArgumentError);
      expect(() => instalments(end: '2026-12-07'), throwsArgumentError);
      expect(instalments(end: '2026-12-08').isInstalments, isTrue);
    });

    test('Q9: between direct debit and subscription at any time', () {
      final rent = rule('Rent', 850, 1);
      expect(rent.canChangeKind(RecurringKind.subscription, today), isTrue);
      expect(rent.canChangeKind(RecurringKind.directDebit, today), isTrue);
      final netflix = rule(
        'Netflix',
        13.49,
        5,
        kind: RecurringKind.subscription,
      );
      expect(netflix.canChangeKind(RecurringKind.directDebit, today), isTrue);
    });

    test('Q9: to or from instalments only before the first payment', () {
      final started = rule('Rent', 850, 1);
      expect(started.hasStarted(today), isTrue);
      expect(started.canChangeKind(RecurringKind.instalments, today), isFalse);
      final later = rule('Gym', 30, 15, start: '2026-12-15');
      expect(later.hasStarted(today), isFalse);
      expect(later.canChangeKind(RecurringKind.instalments, today), isTrue);

      // A first payment today is posted on save: started.
      final sofa = plan('Sofa', 1200, 4, '2026-12-12');
      expect(sofa.canChangeKind(RecurringKind.directDebit, today), isFalse);
      expect(sofa.canChangeKind(RecurringKind.subscription, today), isFalse);
      expect(sofa.canChangeKind(RecurringKind.instalments, today), isTrue);
      final phone = plan('Phone', 600, 10, '2027-01-03');
      expect(phone.canChangeKind(RecurringKind.directDebit, today), isTrue);
      expect(phone.canChangeKind(RecurringKind.subscription, today), isTrue);
    });
  });

  group('the split (R13, R15, AC3)', () {
    test('100.00 € in 3: 33.34 €, then 33.33 € and 33.33 €', () {
      final split = InstalmentPlan.split(
        total: eur(100),
        count: 3,
        firstPayment: today,
      );
      expect(split.amounts, [eur(33.34), eur(33.33), eur(33.33)]);
      expect(split.dueDates, [
        d('2026-12-12'),
        d('2027-01-12'),
        d('2027-02-12'),
      ]);
      expect(split.isEven, isFalse);
      expect(split.firstAmount, eur(33.34));
      expect(split.otherAmount, eur(33.33));
      expect(split.total, eur(100));
      // Stored (Data): first payment, last payment, and two prices.
      expect(split.firstPayment, d('2026-12-12'));
      expect(split.lastPayment, d('2027-02-12'));
      expect(split.dayOfMonth, 12);
      expect(split.prices, [
        Effective(d('2026-12-12'), eur(33.34)),
        Effective(d('2027-01-12'), eur(33.33)),
      ]);
    });

    test('400.00 € in 4: four payments of 100.00 €, one price', () {
      final split = InstalmentPlan.split(
        total: eur(400),
        count: 4,
        firstPayment: d('2026-11-08'),
      );
      expect(split.amounts, List.filled(4, eur(100)));
      expect(split.isEven, isTrue);
      expect(split.lastPayment, d('2027-02-08'));
      expect(split.prices, [Effective(d('2026-11-08'), eur(100))]);
    });

    test('299.00 € in 3 from 31 January 2027: the end of the month', () {
      final split = InstalmentPlan.split(
        total: eur(299),
        count: 3,
        firstPayment: d('2027-01-31'),
      );
      expect(split.amounts, [eur(99.68), eur(99.66), eur(99.66)]);
      expect(split.dueDates, [
        d('2027-01-31'),
        d('2027-02-28'),
        d('2027-03-31'),
      ]);
      expect(split.dayOfMonth, 31);

      // Saved as a rule, it gives back the same payments.
      final rule = plan('Bike', 299, 3, '2027-01-31');
      expect(rule.endDate, d('2027-03-31'));
      expect(
        [
          for (final o in rule.occurrencesBetween(
            d('2027-01-01'),
            d('2028-01-01'),
          ))
            '${o.dueDate} ${o.amount.toDecimalString()}',
        ],
        ['2027-01-31 99.68', '2027-02-28 99.66', '2027-03-31 99.66'],
      );
    });

    test('the number and the total are derived from the rule (Q3)', () {
      final machine = plan('Washing machine', 400, 4, '2026-11-08');
      final derived = InstalmentPlan.of(machine)!;
      expect(derived.count, 4);
      expect(derived.total, eur(400));
      expect(derived.firstPayment, d('2026-11-08'));
      expect(derived.lastPayment, d('2027-02-08'));
      expect(
        InstalmentPlan.of(plan('Cents', 100, 3, '2026-12-12'))!.total,
        eur(100),
      );
      // Computed once per rule.
      expect(identical(InstalmentPlan.of(machine), derived), isTrue);
    });
  });

  group('what can be saved (R12, R13, R21)', () {
    test('a number is needed, from 2 to 60', () {
      expect(
        InstalmentPlan.check(total: eur(400), count: null),
        InstalmentPlanError.countMissing,
      );
      for (final count in [0, 1, 61, 100]) {
        expect(
          InstalmentPlan.check(total: eur(400), count: count),
          InstalmentPlanError.countOutOfRange,
          reason: '$count',
        );
      }
      for (final count in [2, 6, 60]) {
        expect(InstalmentPlan.check(total: eur(400), count: count), isNull);
      }
      expect(InstalmentPlan.countPills, [2, 3, 4, 10, 12]);
    });

    test('at least 0.01 € a payment: 0.02 € in 3 is too small', () {
      expect(
        InstalmentPlan.check(total: eur(0.02), count: 3),
        InstalmentPlanError.totalTooSmall,
      );
      expect(
        InstalmentPlan.check(total: eur(0), count: 2),
        InstalmentPlanError.totalTooSmall,
      );
      expect(InstalmentPlan.check(total: eur(0.03), count: 3), isNull);
      expect(
        () => InstalmentPlan.split(
          total: eur(0.02),
          count: 3,
          firstPayment: today,
        ),
        throwsArgumentError,
      );
    });

    test('a started plan cannot have fewer payments than those taken', () {
      expect(
        InstalmentPlan.check(total: eur(400), count: 2, taken: 3),
        InstalmentPlanError.countBelowTaken,
      );
      expect(InstalmentPlan.check(total: eur(400), count: 3, taken: 3), isNull);
    });
  });

  group('posting (R16, AC5)', () {
    test('every payment due since the first, none after the last', () {
      final machine = plan('Washing machine', 400, 4, '2026-11-08');
      expect(
        machine.dueDatesBetween(d('2026-01-01'), d('2030-01-01')).toList(),
        [d('2026-11-08'), d('2026-12-08'), d('2027-01-08'), d('2027-02-08')],
      );
      expect(machine.dueDatesBetween(d('2026-01-01'), today).toList(), [
        d('2026-11-08'),
        d('2026-12-08'),
      ]);
    });
  });

  group('which instalment (R17, AC6)', () {
    final machine = plan('Washing machine', 400, 4, '2026-11-08');
    final instalments = InstalmentPlan.of(machine)!;

    test('8 December 2026 is 2/4, 8 February 2027 the last', () {
      final second = instalments.numberOf(posted(machine, '2026-12-08').id)!;
      expect((second.number, second.count, second.isLast), (2, 4, false));
      expect(second.toString(), '2/4');
      final last = instalments.numberOf(posted(machine, '2027-02-08').id)!;
      expect((last.number, last.isLast), (4, true));
    });

    test('found from the id: an edited amount or date keeps its number', () {
      final edited = Transaction(
        id: posted(machine, '2026-12-08').id,
        date: d('2026-12-10'),
        amount: eur(95),
        envelopeId: 'misc',
        recurringRuleId: machine.id,
      );
      expect(instalments.numberOf(edited.id)?.number, 2);
    });

    test('another transaction is no instalment', () {
      expect(instalments.numberOf('other'), isNull);
      final rent = rule('Rent', 850, 1);
      expect(instalments.numberOf(posted(rent, '2026-12-01').id), isNull);
    });
  });

  group('what is left (R18, AC7)', () {
    final machine = plan('Washing machine', 400, 4, '2026-11-08');
    final instalments = InstalmentPlan.of(machine)!;

    test('on 12 December 2026: 2 payments left · 200.00 €', () {
      final left = instalments.leftAfter(today);
      expect((left.count, left.total, left.paidOff), (2, eur(200), false));
      expect(instalments.takenOn(today), 2);
    });

    test('1 payment left on 8 January; paid off on the last day', () {
      final left = instalments.leftAfter(d('2027-01-08'));
      expect((left.count, left.total), (1, eur(100)));
      expect(instalments.leftAfter(d('2027-02-08')).paidOff, isTrue);
      expect(instalments.leftAfter(d('2027-02-08')).total, eur(0));
    });

    test('before the first payment, the whole plan', () {
      final left = instalments.leftAfter(d('2026-11-01'));
      expect((left.count, left.total), (4, eur(400)));
      expect(instalments.takenOn(d('2026-11-01')), 0);
    });
  });

  group('editing a started plan (R21, AC10)', () {
    // On 12 December 2026, "Sofa", 1,200.00 € in 4 from today: 300.00 € is
    // posted at once. It was 1,000.00 €.
    final sofa = plan('Sofa', 1200, 4, '2026-12-12');
    final fixed = plan('Sofa', 1000, 4, '2026-12-12');

    test('the payment still at the plan amount becomes 250.00 €', () {
      final first = posted(sofa, '2026-12-12');
      expect(first.amount, eur(300));
      expect(
        InstalmentPlan.repriced(
          before: sofa,
          after: fixed,
          transactions: [first],
        ),
        {first.id: eur(250)},
      );
    });

    test('a payment changed by hand keeps its amount', () {
      final byHand = posted(sofa, '2026-12-12', amount: 310);
      expect(
        InstalmentPlan.repriced(
          before: sofa,
          after: fixed,
          transactions: [byHand],
        ),
        isEmpty,
      );
      // What is left is the plan's: 3 payments left · 750.00 €.
      final left = InstalmentPlan.of(fixed)!.leftAfter(today);
      expect((left.count, left.total), (3, eur(750)));
    });

    test('a deleted payment stays deleted; others are left alone', () {
      final rent = rule('Rent', 300, 12);
      expect(
        InstalmentPlan.repriced(
          before: sofa,
          after: fixed,
          transactions: [posted(rent, '2026-12-12')],
        ),
        isEmpty,
      );
    });

    test('a new number divides the plan again from its first payment', () {
      final machine = plan('Washing machine', 400, 4, '2026-11-08');
      final longer = plan('Washing machine', 400, 5, '2026-11-08');
      final transactions = [
        posted(machine, '2026-11-08'),
        posted(machine, '2026-12-08'),
      ];
      expect(
        InstalmentPlan.repriced(
          before: machine,
          after: longer,
          transactions: transactions,
        ),
        {for (final t in transactions) t.id: eur(80)},
      );
      expect(InstalmentPlan.of(machine)!.takenOn(today), 2);
    });
  });

  group('Recurring in three groups (R7, AC8)', () {
    // The budget of the screenshots, on 12 December 2026.
    final rent = rule('Rent', 850, 1, envelope: 'home');
    final streaming = rule(
      'Video streaming',
      13.49,
      5,
      kind: RecurringKind.subscription,
    );
    final music = rule(
      'Music',
      10.99,
      20,
      kind: RecurringKind.subscription,
      commitment: '2027-01-20',
      renewal: 1,
    );
    final phone = rule(
      'Phone plan',
      15.99,
      25,
      kind: RecurringKind.subscription,
      commitment: '2027-06-25',
    );
    final car = rule(
      'Car insurance',
      480,
      1,
      kind: RecurringKind.subscription,
      frequency: RecurrenceFrequency.yearly,
      month: 3,
      commitment: '2027-03-01',
      renewal: 12,
    );
    final machine = plan('Washing machine', 400, 4, '2026-11-08');
    final gym = rule(
      'Gym',
      30,
      3,
      kind: RecurringKind.subscription,
      end: '2026-10-03',
    );
    final oldLoan = rule('Old loan', 120, 10, end: '2026-06-10');
    final rules = [streaming, machine, music, rent, car, phone, gym, oldLoan];
    final december = BudgetPeriod(d('2026-12-01'), d('2026-12-31'));

    RecurringOverview overview(CalendarDate today, {Set<String>? posted}) =>
        RecurringOverview.of(
          rules,
          period: december,
          today: today,
          currency: Currency.eur,
          posted:
              posted ??
              {
                EnveloIds.occurrenceId(rent.id, d('2026-12-01')),
                EnveloIds.occurrenceId(machine.id, d('2026-12-08')),
                EnveloIds.occurrenceId(streaming.id, d('2026-12-05')),
              },
        );

    test('DIRECT DEBITS, "850.00 € per month": Rent, paid on Dec 1', () {
      final groups = overview(today);
      expect(groups.directDebits.map((p) => p.rule.name), ['Rent']);
      final payment = groups.directDebits.single;
      expect(payment.occurrence.dueDate, d('2026-12-01'));
      expect(payment.paid, isTrue);
      expect(groups.directDebitsCost.perMonth, eur(850));
    });

    test('SUBSCRIPTIONS in spec 0011, R6\'s order, with their totals', () {
      final groups = overview(today);
      expect(groups.subscriptions.map((s) => s.rule.name), [
        'Music',
        'Phone plan',
        'Car insurance',
        'Video streaming',
      ]);
      final music = groups.subscriptions.first.status;
      expect(music.state, SubscriptionState.renewsOn);
      expect(music.isSoon(today), isTrue);
      expect(groups.subscriptions[2].status.isSoon(today), isFalse);
      // 13.49 + 10.99 + 15.99 = 40.47 € a month and 480.00 € a year.
      expect(groups.subscriptionsCost.perYear, eur(965.64));
      expect(groups.subscriptionsCost.perMonth, eur(80.47));
    });

    test('IN INSTALMENTS, "200.00 € left to pay": the washing machine', () {
      final groups = overview(today);
      final payment = groups.instalments.single;
      expect(payment.rule.name, 'Washing machine');
      expect(payment.occurrence.dueDate, d('2026-12-08'));
      expect(payment.occurrence.amount, eur(100));
      expect(payment.paid, isTrue);
      expect(groups.leftToPay, eur(200));
    });

    test('ENDED holds every kind, the most recently ended first', () {
      expect(overview(today).ended.map((r) => r.name), ['Gym', 'Old loan']);
    });

    test('the tiles count every payment not ended', () {
      final groups = overview(today);
      expect(
        groups.cost.perYear,
        groups.directDebitsCost.perYear +
            groups.subscriptionsCost.perYear +
            eur(200),
      );
    });

    test('a plan is listed on its last day and ENDED the day after', () {
      final february = BudgetPeriod(d('2027-02-01'), d('2027-02-28'));
      RecurringOverview on(String day) => RecurringOverview.of(
        rules,
        period: february,
        today: d(day),
        currency: Currency.eur,
        posted: const {},
      );
      final last = on('2027-02-08');
      expect(last.instalments.single.occurrence.dueDate, d('2027-02-08'));
      expect(last.leftToPay, eur(0));
      expect(on('2027-02-09').instalments, isEmpty);
      expect(on('2027-02-09').ended.first.name, 'Washing machine');
    });

    test('a subscription that ends soon comes first, by date', () {
      final ending = rule(
        'Box',
        29.99,
        15,
        kind: RecurringKind.subscription,
        commitment: '2027-01-15',
      );
      final groups = RecurringOverview.of(
        [...rules, ending],
        period: december,
        today: today,
        currency: Currency.eur,
        posted: const {},
      );
      expect(groups.subscriptions.first.rule.name, 'Box');
      expect(
        groups.subscriptions.first.status.state,
        SubscriptionState.committedUntil,
      );
    });
  });

  group('reminders and the import (R24, R26, R27)', () {
    test('a direct debit with contract fields gets no reminder', () {
      final leftOver = rule('Phone plan', 19.99, 12, commitment: '2027-01-12');
      final data = BudgetData(
        currency: Currency.eur,
        periodRule: PeriodRule.firstOfMonth,
        envelopes: const [Envelope(id: 'misc', name: 'Misc', isDefault: true)],
        allocations: const [],
        transactions: const [],
        recurringRules: [leftOver],
      );
      final planned = NotificationPlanner.plan(
        data,
        const NotificationSettings(enabled: true),
        today: today,
      ).whereType<SubscriptionReminder>();
      expect(planned, isEmpty);
    });

    test('the import never proposes a new price for an instalment plan', () {
      final entries = analyzeImportLines(
        [
          line('2026-11-08', -110, 'PRLV SEPA DARTY 4X'),
          line('2026-12-08', -110, 'PRLV SEPA DARTY 4X'),
        ],
        envelopes: const [
          Envelope(id: 'misc', name: 'Misc', icon: 'misc', isDefault: true),
        ],
      );
      final candidates = findRecurring(entries);
      expect(candidates, hasLength(1));
      final machine = RecurringRule(
        id: 'machine',
        name: 'Washing machine',
        envelopeId: 'misc',
        kind: RecurringKind.instalments,
        frequency: RecurrenceFrequency.monthly,
        dayOfMonth: 8,
        startDate: d('2026-11-08'),
        endDate: d('2027-02-08'),
        prices: [Effective(d('2026-11-08'), eur(100))],
        payeeKey: candidates.single.payeeKey,
      );
      expect(
        recurringProposals(candidates, rules: [machine], today: today),
        isEmpty,
      );
    });

    test('the import creates subscriptions and direct debits only', () {
      final entries = analyzeImportLines(
        [
          line('2026-11-05', -13.49, 'PRLV SEPA NETFLIX'),
          line('2026-12-05', -13.49, 'PRLV SEPA NETFLIX'),
        ],
        envelopes: const [
          Envelope(id: 'misc', name: 'Misc', icon: 'misc', isDefault: true),
        ],
      );
      final netflix = findRecurring(entries).single;
      expect(netflix.kindIn('misc'), RecurringKind.subscription);
      expect(netflix.kindIn('insurance'), RecurringKind.directDebit);
    });
  });
}

ImportLine line(String date, num amount, String label) =>
    ImportLine(date: d(date), amount: eur(amount), label: label);
