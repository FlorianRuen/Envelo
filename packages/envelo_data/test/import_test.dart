import 'package:drift/native.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:test/test.dart';

CalendarDate d(String iso) => CalendarDate.parse(iso);
Money eur(num amount) => Money((amount * 100).round(), Currency.eur);

/// Sam's budget of spec 0009's second example: Groceries at 400 €, a
/// recurring Netflix at 13.49 € on the 5th, a Salary of 2,350 € on the
/// 26th; periods from the 1st.
void main() {
  late EnveloDatabase db;
  late BudgetRepository repository;
  final today = d('2026-12-11');
  var clock = DateTime.utc(2026, 12, 11, 12);

  setUp(() async {
    db = EnveloDatabase(NativeDatabase.memory());
    repository = BudgetRepository(db, now: () => clock);
    await repository.completeSetup(
      SetupPlan(
        currency: Currency.eur,
        periodStartDay: 1,
        defaultEnvelopeName: 'Misc',
        members: [
          MemberDraft(
            name: 'Sam',
            incomes: [
              IncomeDraft(label: 'Salary', amount: eur(2350), payDay: 26),
            ],
          ),
        ],
        envelopes: [
          EnvelopeDraft(
            name: 'Groceries',
            allocation: eur(400),
            icon: 'groceries',
          ),
          EnvelopeDraft(
            name: 'Subscriptions',
            allocation: eur(30),
            icon: 'subscriptions',
          ),
        ],
        recurringRules: [
          RecurringRuleDraft(
            name: 'Netflix',
            envelopeName: 'Subscriptions',
            frequency: RecurrenceFrequency.monthly,
            dayOfMonth: 5,
            prices: [Effective(d('2026-01-05'), eur(13.49))],
          ),
        ],
      ),
      // Set up in October: the current period's allocation is a change.
      today: d('2026-10-02'),
    );
  });

  tearDown(() => db.close());

  Future<BudgetSnapshot> snapshot() async => (await repository.loadSnapshot())!;

  String envelopeId(BudgetSnapshot s, String name) =>
      s.data.envelopes.firstWhere((e) => e.name == name).id;

  Money allocation(BudgetSnapshot s, String name, String on) =>
      BudgetEngine.summarize(
        s.data,
        s.periodOf(d(on)),
        today: d(on),
      ).envelopes.firstWhere((e) => e.envelope.name == name).allocated;

  Future<ImportResult> applyExample() async {
    final s = await snapshot();
    return repository.applyImport(
      ImportPlan(
        allocations: {
          envelopeId(s, 'Groceries'): eur(420),
          newWithdrawalsEnvelopeId: eur(60),
        },
        newEnvelopes: {
          newWithdrawalsEnvelopeId: EnvelopeDraft(
            name: 'Withdrawals',
            allocation: eur(60),
            icon: withdrawalsIcon,
          ),
        },
        newRecurringRules: [
          RecurringRuleDraft(
            name: 'Spotify',
            envelopeId: envelopeId(s, 'Subscriptions'),
            frequency: RecurrenceFrequency.monthly,
            dayOfMonth: 9,
            startDate: d('2026-12-09'),
            prices: [Effective(d('2026-12-09'), eur(11.12))],
            payeeKey: 'SPOTIFY',
          ),
        ],
        newPrices: [
          ImportPriceChange(
            ruleId: s.data.recurringRules.single.id,
            from: d('2027-01-05'),
            amount: eur(15.99),
            payeeKey: 'NETFLIX COM',
          ),
        ],
        incomeAmounts: [
          ImportIncomeChange(
            incomeId: s.data.incomes.single.id,
            amount: eur(2410),
            payeeKey: 'ACME SAS SALAIRE',
          ),
        ],
        newIncomes: [
          ImportNewIncome(
            label: 'Globex',
            amount: eur(300),
            payDay: 15,
            memberId: s.members.single.id,
            payeeKey: 'GLOBEX',
          ),
        ],
        payeeRules: {
          'E LECLERC PARIS': envelopeId(s, 'Groceries'),
          'RETRAIT DAB': newWithdrawalsEnvelopeId,
        },
      ),
      today: today,
    );
  }

  test(
    'applying changes the current period on, not the past (R24, R33)',
    () async {
      final result = await applyExample();
      expect(result.allocationsChanged, 1);
      expect(result.recurringAdded, 1);
      expect(result.pricesChanged, 1);
      expect(result.incomesUpdated, 1);
      expect(result.incomesAdded, 1);
      expect(result.rulesSaved, 2);

      final s = await snapshot();
      expect(allocation(s, 'Groceries', '2026-12-11'), eur(420));
      expect(allocation(s, 'Groceries', '2026-10-15'), eur(400));

      final withdrawals = s.data.envelopes.firstWhere(
        (e) => e.icon == withdrawalsIcon,
      );
      expect(result.newEnvelopeIds, {newWithdrawalsEnvelopeId: withdrawals.id});
      expect(allocation(s, 'Withdrawals', '2026-12-11'), eur(60));
      expect(
        s.payeeRules.map((r) => (r.payeeKey, r.envelopeId)),
        unorderedEquals([
          ('E LECLERC PARIS', envelopeId(s, 'Groceries')),
          ('RETRAIT DAB', withdrawals.id),
        ]),
      );

      final netflix = s.data.recurringRules.firstWhere(
        (r) => r.name == 'Netflix',
      );
      expect(netflix.priceOn(d('2026-12-05')), eur(13.49));
      expect(netflix.priceOn(d('2027-01-05')), eur(15.99));
      expect(netflix.payeeKey, 'NETFLIX COM');
      final spotify = s.data.recurringRules.firstWhere(
        (r) => r.name == 'Spotify',
      );
      expect(spotify.startDate, d('2026-12-09'));
      expect(spotify.payeeKey, 'SPOTIFY');

      final salary = s.data.incomes.firstWhere((i) => i.label == 'Salary');
      expect(salary.payeeKey, 'ACME SAS SALAIRE');
      final summary = BudgetEngine.summarize(
        s.data,
        s.periodOf(today),
        today: today,
      );
      expect(summary.income, eur(2410 + 300));
      final october = BudgetEngine.summarize(
        s.data,
        s.periodOf(d('2026-10-15')),
        today: d('2026-10-15'),
      );
      expect(october.income, eur(2350));
    },
  );

  test('undo puts everything back (R33)', () async {
    final before = await snapshot();
    final result = await applyExample();
    clock = clock.add(const Duration(minutes: 1));
    await repository.undoImport(result.undo);

    final s = await snapshot();
    expect(
      s.data.envelopes.map((e) => e.name),
      before.data.envelopes.map((e) => e.name),
    );
    expect(allocation(s, 'Groceries', '2026-12-11'), eur(400));
    expect(s.data.recurringRules.map((r) => r.name), ['Netflix']);
    final netflix = s.data.recurringRules.single;
    expect(netflix.priceOn(d('2027-01-05')), eur(13.49));
    expect(netflix.payeeKey, isNull);
    expect(s.data.incomes.map((i) => i.label), ['Salary']);
    expect(s.data.incomes.single.payeeKey, isNull);
    expect(
      BudgetEngine.summarize(s.data, s.periodOf(today), today: today).income,
      eur(2350),
    );
    expect(s.payeeRules, isEmpty);
  });

  test('several envelopes created, used by recurring payments and rules '
      '(spec 0010, R10)', () async {
    final result = await repository.applyImport(
      ImportPlan(
        allocations: {
          newTaxesEnvelopeId: eur(210),
          newBankFeesEnvelopeId: eur(10),
        },
        newEnvelopes: {
          newTaxesEnvelopeId: EnvelopeDraft(
            name: 'Taxes',
            allocation: eur(210),
            icon: 'taxes',
          ),
          newBankFeesEnvelopeId: EnvelopeDraft(
            name: 'Bank fees',
            allocation: eur(10),
            icon: 'bankFees',
          ),
        },
        newRecurringRules: [
          RecurringRuleDraft(
            name: 'DGFIP',
            envelopeId: newTaxesEnvelopeId,
            frequency: RecurrenceFrequency.monthly,
            dayOfMonth: 15,
            startDate: d('2026-12-15'),
            prices: [Effective(d('2026-12-15'), eur(210))],
            payeeKey: 'DGFIP IMPOT',
          ),
        ],
        payeeRules: {'F COTIS EUROCOMPTE': newBankFeesEnvelopeId},
      ),
      today: today,
    );
    expect(result.allocationsChanged, 0);
    final s = await snapshot();
    final taxes = envelopeId(s, 'Taxes');
    final fees = envelopeId(s, 'Bank fees');
    expect(result.newEnvelopeIds, {
      newTaxesEnvelopeId: taxes,
      newBankFeesEnvelopeId: fees,
    });
    expect(allocation(s, 'Taxes', '2026-12-11'), eur(210));
    expect(allocation(s, 'Bank fees', '2026-12-11'), eur(10));
    expect(
      s.data.recurringRules.firstWhere((r) => r.name == 'DGFIP').envelopeId,
      taxes,
    );
    expect(s.payeeRules.single.envelopeId, fees);

    await repository.undoImport(result.undo);
    final after = await snapshot();
    expect(after.data.envelopes.map((e) => e.name), isNot(contains('Taxes')));
  });

  test('undo restores a payee rule the import replaced', () async {
    final s = await snapshot();
    await repository.savePayeeRule('MONOPRIX', envelopeId(s, 'Subscriptions'));
    final result = await repository.applyImport(
      ImportPlan(payeeRules: {'MONOPRIX': envelopeId(s, 'Groceries')}),
      today: today,
    );
    expect(
      (await snapshot()).payeeRules.single.envelopeId,
      envelopeId(s, 'Groceries'),
    );
    await repository.undoImport(result.undo);
    expect(
      (await snapshot()).payeeRules.single.envelopeId,
      envelopeId(s, 'Subscriptions'),
    );
  });

  test(
    'an allocation already changed this period comes back on undo',
    () async {
      final s = await snapshot();
      final groceries = envelopeId(s, 'Groceries');
      await repository.setAllocation(
        groceries,
        from: d('2026-12-01'),
        amount: eur(450),
      );
      final result = await repository.applyImport(
        ImportPlan(allocations: {groceries: eur(420)}),
        today: today,
      );
      expect(allocation(await snapshot(), 'Groceries', '2026-12-11'), eur(420));
      await repository.undoImport(result.undo);
      expect(allocation(await snapshot(), 'Groceries', '2026-12-11'), eur(450));
    },
  );

  test('saving a payee rule replaces the one of the same key', () async {
    final s = await snapshot();
    await repository.savePayeeRule('MONOPRIX', envelopeId(s, 'Subscriptions'));
    await repository.savePayeeRule('MONOPRIX', envelopeId(s, 'Groceries'));
    expect(
      (await snapshot()).payeeRules.single.envelopeId,
      envelopeId(s, 'Groceries'),
    );
  });

  test(
    'a quick start from a bank export saves payee keys and rules (R37)',
    () async {
      final other = BudgetRepository(EnveloDatabase(NativeDatabase.memory()));
      await other.completeSetup(
        SetupPlan(
          currency: Currency.eur,
          periodStartDay: 1,
          defaultEnvelopeName: 'Misc',
          members: [
            MemberDraft(
              name: 'Alex',
              incomes: [
                IncomeDraft(
                  label: 'Acme SAS Salaire',
                  amount: eur(2410),
                  payDay: 26,
                  payeeKey: 'ACME SAS SALAIRE',
                ),
              ],
            ),
          ],
          envelopes: [
            EnvelopeDraft(
              name: 'Outings',
              allocation: eur(40),
              icon: 'outings',
            ),
          ],
          recurringRules: [
            RecurringRuleDraft(
              name: 'Netflix.com',
              envelopeName: 'Misc',
              frequency: RecurrenceFrequency.monthly,
              dayOfMonth: 5,
              startDate: d('2026-12-05'),
              prices: [Effective(d('2026-12-05'), eur(13.49))],
              payeeKey: 'NETFLIX COM',
            ),
          ],
          payeeRules: {'LA TABLE DE ZOE PARIS': 'Outings', 'LIVRET A': 'Misc'},
          defaultAllocation: eur(30),
        ),
        today: d('2026-12-01'),
      );
      final s = (await other.loadSnapshot())!;
      // Misc gets the amount proposed for the lines put in it (R36).
      expect(
        BudgetEngine.summarize(
          s.data,
          s.periodOf(d('2026-12-01')),
          today: d('2026-12-01'),
        ).envelopes.firstWhere((e) => e.envelope.isDefault).allocated,
        eur(30),
      );
      final outings = s.data.envelopes
          .firstWhere((e) => e.name == 'Outings')
          .id;
      expect(s.data.incomes.single.payeeKey, 'ACME SAS SALAIRE');
      expect(s.data.recurringRules.single.payeeKey, 'NETFLIX COM');
      expect(
        s.payeeRules.map((r) => (r.payeeKey, r.envelopeId)),
        unorderedEquals([
          ('LA TABLE DE ZOE PARIS', outings),
          ('LIVRET A', s.defaultEnvelope.id),
        ]),
      );
    },
  );
}
