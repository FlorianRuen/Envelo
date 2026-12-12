import 'package:drift/native.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:test/test.dart';

CalendarDate d(String iso) => CalendarDate.parse(iso);
Money eur(num amount) => Money((amount * 100).round(), Currency.eur);

/// Setup from the product discussion: two salaries, budget renewed on the
/// 28th, Netflix on the 5th, set up on 7 December 2026.
final today = d('2026-12-07');
final plan = SetupPlan(
  currency: Currency.eur,
  periodStartDay: 28,
  defaultEnvelopeName: 'Divers',
  members: [
    MemberDraft(
      name: 'Florian',
      incomes: [IncomeDraft(label: 'Salaire', amount: eur(2000), payDay: 28)],
    ),
    MemberDraft(
      name: 'Alex',
      incomes: [IncomeDraft(label: 'Salaire', amount: eur(1500), payDay: 5)],
    ),
  ],
  envelopes: [
    EnvelopeDraft(name: 'Loyer', allocation: eur(800), icon: 'home'),
    EnvelopeDraft(name: 'Abonnements TV', allocation: eur(100)),
    EnvelopeDraft(name: 'Courses', allocation: eur(200)),
  ],
  recurringRules: [
    RecurringRuleDraft(
      name: 'Netflix',
      envelopeName: 'Abonnements TV',
      frequency: RecurrenceFrequency.monthly,
      dayOfMonth: 5,
      prices: [Effective(d('2026-01-01'), eur(15.99))],
    ),
  ],
);

void main() {
  late EnveloDatabase db;
  late BudgetRepository repository;
  var clock = DateTime.utc(2026, 12, 7, 12);

  setUp(() async {
    db = EnveloDatabase(NativeDatabase.memory());
    repository = BudgetRepository(db, now: () => clock);
  });

  tearDown(() => db.close());

  Future<BudgetSnapshot> setUpBudget() async {
    await repository.completeSetup(plan, today: today);
    return (await repository.loadSnapshot())!;
  }

  String envelopeId(BudgetSnapshot snapshot, String name) =>
      snapshot.data.envelopes.firstWhere((e) => e.name == name).id;

  PeriodSummary summary(BudgetSnapshot s, [CalendarDate? on]) =>
      BudgetEngine.summarize(
        s.data,
        s.periodOf(on ?? today),
        today: on ?? today,
      );

  group('setup', () {
    test('nothing is stored before setup', () async {
      expect(await repository.loadSnapshot(), isNull);
    });

    test('stores the household, envelopes and rules', () async {
      final snapshot = await setUpBudget();
      expect(snapshot.currency, Currency.eur);
      expect(snapshot.periodRule, PeriodRule(28));
      expect(snapshot.members.map((m) => m.name), ['Florian', 'Alex']);
      expect(snapshot.data.envelopes.map((e) => e.name), [
        'Loyer',
        'Abonnements TV',
        'Courses',
        'Divers',
      ]);
      expect(snapshot.defaultEnvelope.name, 'Divers');
      expect(snapshot.data.recurringRules.single.name, 'Netflix');

      final s = summary(snapshot);
      expect(s.period, BudgetPeriod(d('2026-11-28'), d('2026-12-27')));
      expect(s.income, eur(3500));
      expect(s.allocated, eur(1100));
      expect(s.unallocated, eur(2400));
    });

    test('allocations apply from the start of the current period', () async {
      final snapshot = await setUpBudget();
      expect(snapshot.data.allocations.map((a) => a.from).toSet(), {
        d('2026-11-28'),
      });
    });

    test('cannot run twice', () async {
      await setUpBudget();
      expect(
        () => repository.completeSetup(plan, today: today),
        throwsStateError,
      );
    });
  });

  group('recurring operations', () {
    test('payments already due this period are posted at setup', () async {
      await setUpBudget();
      expect(await repository.postDueOccurrences(today: today), 1);
      final snapshot = (await repository.loadSnapshot())!;
      final netflix = snapshot.data.transactions.single;
      expect(netflix.date, d('2026-12-05'));
      expect(netflix.description, 'Netflix');
      expect(summary(snapshot).envelopes[1].spent, eur(15.99));
    });

    test('posting twice does not duplicate', () async {
      await setUpBudget();
      await repository.postDueOccurrences(today: today);
      expect(await repository.postDueOccurrences(today: today), 0);
      final snapshot = (await repository.loadSnapshot())!;
      expect(snapshot.data.transactions, hasLength(1));
    });

    test('catches up months the app was not opened', () async {
      await setUpBudget();
      expect(await repository.postDueOccurrences(today: d('2027-03-06')), 4);
    });

    test('a deleted occurrence is not posted again', () async {
      await setUpBudget();
      await repository.postDueOccurrences(today: today);
      final id = (await repository.loadSnapshot())!.data.transactions.single.id;
      await repository.deleteTransaction(id);
      expect(await repository.postDueOccurrences(today: today), 0);
      final snapshot = (await repository.loadSnapshot())!;
      expect(snapshot.data.transactions, isEmpty);
      expect(snapshot.data.dismissedOccurrenceIds, {id});
    });

    test('moving the due day does not charge the same month twice', () async {
      final snapshot = await setUpBudget();
      await repository.postDueOccurrences(today: today); // 5 December.
      final rule = snapshot.data.recurringRules.single;
      await repository.saveRecurringRule(
        RecurringRuleDraft(
          id: rule.id,
          name: rule.name,
          envelopeId: rule.envelopeId,
          frequency: rule.frequency,
          dayOfMonth: 10,
          startDate: rule.startDate,
          prices: rule.prices.changes,
        ),
      );
      expect(await repository.postDueOccurrences(today: d('2026-12-31')), 0);
      expect(await repository.postDueOccurrences(today: d('2027-01-10')), 1);
      final dates = (await repository.loadSnapshot())!.data.transactions.map(
        (t) => t.date,
      );
      expect(dates, unorderedEquals([d('2026-12-05'), d('2027-01-10')]));
    });

    test('a price change keeps the amounts already posted', () async {
      final snapshot = await setUpBudget();
      await repository.postDueOccurrences(today: today);
      final rule = snapshot.data.recurringRules.single;
      await repository.saveRecurringRule(
        RecurringRuleDraft(
          id: rule.id,
          name: rule.name,
          envelopeId: rule.envelopeId,
          frequency: rule.frequency,
          dayOfMonth: rule.dayOfMonth,
          startDate: rule.startDate,
          prices: [
            ...rule.prices.changes,
            Effective(d('2027-01-01'), eur(17.99)),
          ],
        ),
      );
      await repository.postDueOccurrences(today: d('2027-01-05'));
      final amounts = (await repository.loadSnapshot())!.data.transactions.map(
        (t) => t.amount,
      );
      expect(amounts, unorderedEquals([eur(15.99), eur(17.99)]));
    });

    test('a subscription keeps its commitment; cleared when off', () async {
      final snapshot = await setUpBudget();
      final rule = snapshot.data.recurringRules.single;
      expect(rule.isSubscription, isFalse);
      RecurringRuleDraft draft({
        bool isSubscription = false,
        CalendarDate? commitmentEnd,
        int? renewalMonths,
      }) => RecurringRuleDraft(
        id: rule.id,
        name: rule.name,
        envelopeId: rule.envelopeId,
        frequency: rule.frequency,
        dayOfMonth: rule.dayOfMonth,
        startDate: rule.startDate,
        prices: rule.prices.changes,
        isSubscription: isSubscription,
        commitmentEnd: commitmentEnd,
        renewalMonths: renewalMonths,
      );
      await repository.saveRecurringRule(
        draft(
          isSubscription: true,
          commitmentEnd: d('2026-03-15'),
          renewalMonths: 12,
        ),
      );
      var saved = (await repository.loadSnapshot())!.data.recurringRules.single;
      expect(saved.isSubscription, isTrue);
      expect(saved.commitmentEnd, d('2026-03-15'));
      expect(saved.renewalMonths, 12);
      expect(saved.currentCommitmentEnd(today), d('2027-03-15'));

      await repository.saveRecurringRule(draft());
      saved = (await repository.loadSnapshot())!.data.recurringRules.single;
      expect(saved.isSubscription, isFalse);
      expect(saved.commitmentEnd, isNull);
      expect(saved.renewalMonths, isNull);
    });

    test('stopped at the commitment end, nothing is posted after it', () async {
      final snapshot = await setUpBudget();
      final rule = snapshot.data.recurringRules.single;
      // Gym, 35 € on the 3rd, committed until 3 September 2027, payments
      // stopped at the end (spec 0011).
      await repository.saveRecurringRule(
        RecurringRuleDraft(
          name: 'Gym',
          envelopeId: rule.envelopeId,
          frequency: RecurrenceFrequency.monthly,
          dayOfMonth: 3,
          startDate: d('2027-01-03'),
          endDate: d('2027-09-03'),
          prices: [Effective(d('2027-01-03'), eur(35))],
          isSubscription: true,
          commitmentEnd: d('2027-09-03'),
        ),
      );
      await repository.postDueOccurrences(today: d('2027-12-31'));
      final gym =
          (await repository.loadSnapshot())!.data.transactions
              .where((t) => t.description == 'Gym')
              .map((t) => t.date)
              .toList()
            ..sort();
      expect(gym, hasLength(9));
      expect(gym.last, d('2027-09-03'));
    });

    test('a deleted rule stops posting, its past payments stay', () async {
      final snapshot = await setUpBudget();
      await repository.postDueOccurrences(today: today);
      await repository.deleteRecurringRule(
        snapshot.data.recurringRules.single.id,
      );
      expect(await repository.postDueOccurrences(today: d('2027-02-01')), 0);
      expect(
        (await repository.loadSnapshot())!.data.transactions,
        hasLength(1),
      );
    });
  });

  group('transactions', () {
    test('add, edit, delete and restore', () async {
      final snapshot = await setUpBudget();
      final groceries = envelopeId(snapshot, 'Courses');
      final id = await repository.addTransaction(
        date: today,
        amount: eur(42.50),
        envelopeId: groceries,
        description: '  Marché  ',
      );
      var transaction = (await repository.transaction(id))!;
      expect(transaction.description, 'Marché');
      expect(transaction.kind, TransactionKind.expense);

      await repository.updateTransaction(
        Transaction(
          id: id,
          date: today,
          amount: eur(10),
          envelopeId: groceries,
          kind: TransactionKind.refund,
          description: '',
        ),
      );
      transaction = (await repository.transaction(id))!;
      expect(transaction.amount, eur(10));
      expect(transaction.kind, TransactionKind.refund);
      expect(transaction.description, isNull);

      await repository.deleteTransaction(id);
      expect((await repository.loadSnapshot())!.data.transactions, isEmpty);
      await repository.restoreTransaction(id);
      expect(
        (await repository.loadSnapshot())!.data.transactions,
        hasLength(1),
      );
    });

    test('amounts must be positive', () async {
      final snapshot = await setUpBudget();
      expect(
        () => repository.addTransaction(
          date: today,
          amount: eur(0),
          envelopeId: snapshot.defaultEnvelope.id,
        ),
        throwsArgumentError,
      );
    });

    test('the snapshot stream follows changes', () async {
      final snapshot = await setUpBudget();
      final counts = repository.watchSnapshot().map(
        (s) => s!.data.transactions.length,
      );
      final expectation = expectLater(counts, emitsThrough(1));
      await repository.addTransaction(
        date: today,
        amount: eur(5),
        envelopeId: snapshot.defaultEnvelope.id,
      );
      await expectation;
    });
  });

  group('envelopes', () {
    test('allocation changes keep the history', () async {
      final snapshot = await setUpBudget();
      final groceries = envelopeId(snapshot, 'Courses');
      final nextPeriod = d('2026-12-28');
      await repository.setAllocation(
        groceries,
        from: nextPeriod,
        amount: eur(250),
      );
      await repository.setAllocation(
        groceries,
        from: nextPeriod,
        amount: eur(260),
      );

      final updated = (await repository.loadSnapshot())!;
      final now = summary(updated);
      final next = summary(updated, d('2027-01-02'));
      expect(
        now.envelopes.firstWhere((e) => e.envelope.id == groceries).allocated,
        eur(200),
      );
      expect(
        next.envelopes.firstWhere((e) => e.envelope.id == groceries).allocated,
        eur(260),
      );
      expect(
        updated.data.allocations.where((a) => a.envelopeId == groceries),
        hasLength(2),
      );
    });

    test('create, rename, reorder and archive', () async {
      final snapshot = await setUpBudget();
      final id = await repository.createEnvelope(
        name: 'Sorties',
        allocation: eur(150),
        from: d('2026-11-28'),
      );
      await repository.updateEnvelope(
        id,
        name: 'Sorties & resto',
        icon: 'restaurant',
      );
      final order = [id, ...snapshot.data.envelopes.map((e) => e.id)];
      await repository.reorderEnvelopes(order);
      await repository.archiveEnvelope(id, on: d('2026-12-28'));

      final updated = (await repository.loadSnapshot())!;
      expect(summary(updated).envelopes.first.envelope.name, 'Sorties & resto');
      expect(
        summary(updated, d('2027-01-02')).envelopes.map((e) => e.envelope.id),
        isNot(contains(id)),
      );
    });

    test('the default envelope cannot be archived', () async {
      final snapshot = await setUpBudget();
      expect(
        () =>
            repository.archiveEnvelope(snapshot.defaultEnvelope.id, on: today),
        throwsStateError,
      );
    });
  });

  group('household', () {
    test('actual income replaces the planned one for one period', () async {
      final snapshot = await setUpBudget();
      final salary = snapshot.data.incomes.first.id;
      final start = d('2026-11-28');
      await repository.setIncomeOverride(
        salary,
        periodStart: start,
        amount: eur(2300),
      );
      expect(summary((await repository.loadSnapshot())!).income, eur(3800));

      await repository.setIncomeOverride(
        salary,
        periodStart: start,
        amount: null,
      );
      expect(summary((await repository.loadSnapshot())!).income, eur(3500));
    });

    test('a raise applies from its date', () async {
      final snapshot = await setUpBudget();
      final salary = snapshot.data.incomes.first.id;
      await repository.setIncomeAmount(
        salary,
        from: d('2026-12-28'),
        amount: eur(2100),
      );
      final updated = (await repository.loadSnapshot())!;
      expect(summary(updated).income, eur(3500));
      expect(summary(updated, d('2027-01-02')).income, eur(3600));
    });

    test('removing a member keeps their income', () async {
      final snapshot = await setUpBudget();
      await repository.removeMember(snapshot.members.last.id);
      final updated = (await repository.loadSnapshot())!;
      expect(updated.members, hasLength(1));
      expect(updated.data.incomes, hasLength(2));
      expect(updated.data.incomes.last.memberId, isNull);
    });

    test('the period start day can change', () async {
      await setUpBudget();
      await repository.setPeriodStartDay(1);
      expect((await repository.loadSnapshot())!.periodRule, PeriodRule(1));
      expect(() => repository.setPeriodStartDay(32), throwsArgumentError);
    });
  });

  test('timestamps come from the injected clock', () async {
    clock = DateTime.utc(2027, 1, 1);
    await setUpBudget();
    final row = await db.select(db.envelopes).get();
    expect(
      row.first.updatedAt,
      DateTime.utc(2027, 1, 1).millisecondsSinceEpoch,
    );
  });
}
