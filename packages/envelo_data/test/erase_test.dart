import 'package:drift/native.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:test/test.dart';

CalendarDate d(String iso) => CalendarDate.parse(iso);
Money eur(num amount) => Money((amount * 100).round(), Currency.eur);

/// Erase everything (spec 0014, R8, R10, AC5, AC7).
void main() {
  late EnveloDatabase db;
  late BudgetRepository repository;
  final today = d('2026-12-20');

  setUp(() {
    db = EnveloDatabase(NativeDatabase.memory());
    repository = BudgetRepository(db, now: () => DateTime.utc(2026, 12, 20));
  });

  tearDown(() => db.close());

  /// The trial budget of the spec's first example, with a row in every
  /// table: deleted rows and the import's payee rules included.
  Future<void> setUpTrialBudget() async {
    await repository.completeSetup(
      SetupPlan(
        currency: Currency.eur,
        periodStartDay: 1,
        defaultEnvelopeName: 'Misc',
        members: [
          MemberDraft(
            name: 'Alex',
            incomes: [IncomeDraft(label: 'Salary', amount: eur(2400))],
          ),
        ],
        envelopes: [
          EnvelopeDraft(name: 'Rent', allocation: eur(850)),
          EnvelopeDraft(name: 'Streaming', allocation: eur(20)),
        ],
        recurringRules: [
          RecurringRuleDraft(
            name: 'Netflix',
            envelopeName: 'Streaming',
            frequency: RecurrenceFrequency.monthly,
            dayOfMonth: 4,
            prices: [Effective(d('2026-01-01'), eur(13.49))],
          ),
          RecurringRuleDraft(
            name: 'Rent',
            envelopeName: 'Rent',
            frequency: RecurrenceFrequency.monthly,
            dayOfMonth: 1,
            prices: [Effective(d('2026-01-01'), eur(850))],
          ),
        ],
      ),
      today: d('2026-12-01'),
    );
    await repository.postDueOccurrences(today: today);
    final snapshot = (await repository.loadSnapshot())!;
    final rent = snapshot.data.envelopes.firstWhere((e) => e.name == 'Rent');
    final misc = snapshot.data.envelopes.firstWhere((e) => e.isDefault);
    await repository.addTransaction(
      date: d('2026-12-12'),
      amount: eur(42.30),
      envelopeId: misc.id,
      description: 'Corner bakery',
    );
    final deleted = await repository.addTransaction(
      date: d('2026-12-13'),
      amount: eur(9.90),
      envelopeId: misc.id,
    );
    await repository.deleteTransaction(deleted);
    await repository.setIncomeOverride(
      snapshot.data.incomes.single.id,
      periodStart: snapshot.periodOf(today).start,
      amount: eur(2450),
    );
    await repository.savePayeeRule('LANDLORD SCI', rent.id);
  }

  Future<Map<String, int>> rowCounts() async => {
    for (final table in db.allTables)
      table.actualTableName: await db.select(table).get().then((r) => r.length),
  };

  Future<int> userVersion() async =>
      (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
        'user_version',
      );

  test('the trial budget has rows in every table', () async {
    await setUpTrialBudget();
    final counts = await rowCounts();
    expect(counts, hasLength(11));
    for (final MapEntry(:key, :value) in counts.entries) {
      expect(value, greaterThan(0), reason: key);
    }
  });

  test('AC5: every table is empty after, the schema version unchanged, '
      'and a backup restored after it gives the same budget', () async {
    await setUpTrialBudget();
    final before = await rowCounts();
    final backup = await BackupService(db).export();
    final version = await userVersion();

    await repository.eraseEverything();

    for (final MapEntry(:key, :value) in (await rowCounts()).entries) {
      expect(value, 0, reason: key);
    }
    expect(await userVersion(), version);
    expect(await repository.loadSnapshot(), isNull);

    await BackupService(db).restore(backup);
    expect(await rowCounts(), before);
    final restored = (await repository.loadSnapshot())!;
    expect(restored.members.single.name, 'Alex');
    expect(restored.data.recurringRules.map((r) => r.name), [
      'Netflix',
      'Rent',
    ]);
    expect(restored.payeeRules.single.payeeKey, 'LANDLORD SCI');
    // The deleted transaction is kept deleted, and nothing is posted again.
    expect(await repository.postDueOccurrences(today: today), 0);
  });

  test('erasing an empty database does nothing', () async {
    await repository.eraseEverything();
    expect(await repository.loadSnapshot(), isNull);
  });

  test('the snapshot stream emits no budget after the erase', () async {
    await setUpTrialBudget();
    final snapshots = repository.watchSnapshot();
    expect(await snapshots.first, isNotNull);
    await repository.eraseEverything();
    expect(await snapshots.first, isNull);
  });

  test('AC7: if a table cannot be erased, nothing is erased', () async {
    await setUpTrialBudget();
    final before = await rowCounts();
    // The last table erased refuses, after the others were emptied in the
    // same transaction.
    final last = db.allTables.last.actualTableName;
    await db.customStatement(
      'CREATE TRIGGER refuse_erase BEFORE DELETE ON $last '
      "BEGIN SELECT RAISE(ABORT, 'disk full'); END",
    );

    await expectLater(repository.eraseEverything(), throwsA(anything));

    expect(await rowCounts(), before);
    expect(await repository.loadSnapshot(), isNotNull);
  });
}
