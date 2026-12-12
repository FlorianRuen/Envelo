import 'dart:convert';

import 'package:drift/native.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:test/test.dart';

CalendarDate d(String iso) => CalendarDate.parse(iso);
Money eur(num amount) => Money((amount * 100).round(), Currency.eur);

void main() {
  late EnveloDatabase source;
  late EnveloDatabase target;

  setUp(() async {
    source = EnveloDatabase(NativeDatabase.memory());
    target = EnveloDatabase(NativeDatabase.memory());
    final repository = BudgetRepository(source);
    await repository.completeSetup(
      SetupPlan(
        currency: Currency.usd,
        periodStartDay: 1,
        defaultEnvelopeName: 'Misc',
        members: [
          MemberDraft(
            name: 'Sam',
            incomes: [IncomeDraft(label: 'Salary', amount: eur(3000))],
          ),
        ],
        envelopes: [EnvelopeDraft(name: 'Rent', allocation: eur(1200))],
        recurringRules: [
          RecurringRuleDraft(
            name: 'Gym',
            envelopeName: 'Rent',
            frequency: RecurrenceFrequency.monthly,
            dayOfMonth: 2,
            prices: [Effective(d('2026-01-01'), eur(30))],
          ),
        ],
      ),
      today: d('2026-12-07'),
    );
    await repository.postDueOccurrences(today: d('2026-12-07'));
    final occurrence =
        (await repository.loadSnapshot())!.data.transactions.single;
    await repository.deleteTransaction(occurrence.id);
  });

  tearDown(() async {
    await source.close();
    await target.close();
  });

  test('restoring an export gives back the same budget', () async {
    final json = await BackupService(source).export();
    await BackupService(target).restore(json);

    final original = (await BudgetRepository(source).loadSnapshot())!;
    final restored = (await BudgetRepository(target).loadSnapshot())!;
    expect(restored.currency, Currency.usd);
    expect(restored.members.single.name, 'Sam');
    expect(
      restored.data.envelopes.map((e) => e.name),
      original.data.envelopes.map((e) => e.name),
    );
    expect(restored.data.recurringRules.single.name, 'Gym');
    // The deleted occurrence is kept as deleted: it is not posted again.
    expect(
      restored.data.dismissedOccurrenceIds,
      original.data.dismissedOccurrenceIds,
    );
    expect(
      await BudgetRepository(target).postDueOccurrences(today: d('2026-12-07')),
      0,
    );
  });

  test('restoring replaces what was there', () async {
    final json = await BackupService(source).export();
    final other = BudgetRepository(target);
    await other.completeSetup(
      const SetupPlan(
        currency: Currency.eur,
        periodStartDay: 15,
        defaultEnvelopeName: 'Divers',
      ),
      today: d('2026-12-07'),
    );
    await BackupService(target).restore(json);
    final restored = (await other.loadSnapshot())!;
    expect(restored.currency, Currency.usd);
    expect(restored.data.envelopes.map((e) => e.name), ['Rent', 'Misc']);
  });

  test('the export is readable JSON with its format and version', () async {
    final document = jsonDecode(await BackupService(source).export()) as Map;
    expect(document['format'], 'envelo-backup');
    expect(document['version'], 3);
    expect((document['tables'] as Map).keys, contains('transactions'));
  });

  test('payee rules and payee keys are kept (version 2)', () async {
    final repository = BudgetRepository(source);
    final snapshot = (await repository.loadSnapshot())!;
    final rent = snapshot.data.envelopes.firstWhere((e) => e.name == 'Rent');
    await repository.applyImport(
      ImportPlan(
        incomeAmounts: [
          ImportIncomeChange(
            incomeId: snapshot.data.incomes.single.id,
            amount: eur(3100),
            payeeKey: 'ACME SAS SALAIRE',
          ),
        ],
        payeeRules: {'FONCIA GESTION': rent.id},
      ),
      today: d('2026-12-07'),
    );
    await BackupService(target).restore(await BackupService(source).export());
    final restored = (await BudgetRepository(target).loadSnapshot())!;
    expect(restored.payeeRules.single.payeeKey, 'FONCIA GESTION');
    expect(restored.payeeRules.single.envelopeId, rent.id);
    expect(restored.data.incomes.single.payeeKey, 'ACME SAS SALAIRE');
  });

  test('a version 1 backup is still read', () async {
    final document = jsonDecode(
      await BackupService(source).export(),
    ) as Map<String, Object?>;
    document['version'] = 1;
    final tables = document['tables']! as Map<String, Object?>;
    tables.remove('payee_rules');
    for (final table in ['incomes', 'recurring_rules']) {
      for (final row in tables[table]! as List) {
        (row as Map).remove('payeeKey');
      }
    }
    await BackupService(target).restore(jsonEncode(document));
    final restored = (await BudgetRepository(target).loadSnapshot())!;
    expect(restored.data.recurringRules.single.name, 'Gym');
    expect(restored.data.recurringRules.single.payeeKey, isNull);
    expect(restored.payeeRules, isEmpty);
  });

  test('a version 2 backup is still read, with no subscription', () async {
    final document = jsonDecode(
      await BackupService(source).export(),
    ) as Map<String, Object?>;
    document['version'] = 2;
    final tables = document['tables']! as Map<String, Object?>;
    for (final row in tables['recurring_rules']! as List) {
      (row as Map)
        ..remove('isSubscription')
        ..remove('commitmentEnd')
        ..remove('renewalMonths');
    }
    await BackupService(target).restore(jsonEncode(document));
    final rule = (await BudgetRepository(
      target,
    ).loadSnapshot())!.data.recurringRules.single;
    expect(rule.name, 'Gym');
    expect(rule.isSubscription, isFalse);
    expect(rule.commitmentEnd, isNull);
    expect(rule.renewalMonths, isNull);
  });

  test('a version 3 backup holds the subscription fields', () async {
    final repository = BudgetRepository(source);
    final gym = (await repository.loadSnapshot())!.data.recurringRules.single;
    await repository.saveRecurringRule(
      RecurringRuleDraft(
        id: gym.id,
        name: gym.name,
        envelopeId: gym.envelopeId,
        frequency: gym.frequency,
        dayOfMonth: gym.dayOfMonth,
        startDate: gym.startDate,
        prices: gym.prices.changes,
        isSubscription: true,
        commitmentEnd: d('2027-03-01'),
        renewalMonths: 12,
      ),
    );
    final json = await BackupService(source).export();
    final row =
        ((jsonDecode(json) as Map)['tables'] as Map)['recurring_rules'] as List;
    expect((row.single as Map)['isSubscription'], isTrue);
    expect((row.single as Map)['commitmentEnd'], '2027-03-01');
    expect((row.single as Map)['renewalMonths'], 12);

    await BackupService(target).restore(json);
    final rule = (await BudgetRepository(
      target,
    ).loadSnapshot())!.data.recurringRules.single;
    expect(rule.isSubscription, isTrue);
    expect(rule.commitmentEnd, d('2027-03-01'));
    expect(rule.renewalMonths, 12);
  });

  group('invalid files are rejected and change nothing', () {
    for (final (name, content) in [
      ('not JSON', 'hello'),
      ('another JSON document', '{"name": "x"}'),
      (
        'a newer version',
        '{"format": "envelo-backup", "version": 99, "tables": {}}',
      ),
      (
        'broken rows',
        '{"format": "envelo-backup", "version": 1, "tables": {"envelopes": [{"id": 3}]}}',
      ),
    ]) {
      test(name, () async {
        await expectLater(
          BackupService(source).restore(content),
          throwsA(isA<BackupFormatException>()),
        );
        expect(
          (await BudgetRepository(source).loadSnapshot())!.members,
          hasLength(1),
        );
      });
    }
  });
}
