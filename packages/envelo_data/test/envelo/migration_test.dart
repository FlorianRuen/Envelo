// Started from `dart run drift_dev make-migrations`; uses package:test, as
// the rest of envelo_data.
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:envelo_data/src/database.dart';
import 'package:test/test.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('every migration gives the current schema', () {
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      for (final toVersion in versions.skip(i + 1)) {
        test('from $fromVersion to $toVersion', () async {
          final schema = await verifier.schemaAt(fromVersion);
          final db = EnveloDatabase(schema.newConnection());
          await verifier.migrateAndValidate(db, toVersion);
          await db.close();
        });
      }
    }
  });

  test('1 to 2 keeps incomes and recurring rules, with no payee key', () async {
    const income = v1.IncomesData(
      id: 'income',
      deleted: 0,
      updatedAt: 1,
      label: 'Salary',
      payDay: 26,
      sortOrder: 0,
    );
    const rule = v1.RecurringRulesData(
      id: 'rule',
      deleted: 0,
      updatedAt: 1,
      name: 'Netflix',
      envelopeId: 'envelope',
      frequency: 'monthly',
      dayOfMonth: 5,
      startDate: '2026-01-05',
      pricingMode: 'fixed',
    );
    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: EnveloDatabase.new,
      createItems: (batch, oldDb) {
        batch.insert(oldDb.incomes, income);
        batch.insert(oldDb.recurringRules, rule);
      },
      validateItems: (newDb) async {
        expect(await newDb.select(newDb.incomes).get(), [
          const v2.IncomesData(
            id: 'income',
            deleted: 0,
            updatedAt: 1,
            label: 'Salary',
            payDay: 26,
            sortOrder: 0,
          ),
        ]);
        expect(await newDb.select(newDb.recurringRules).get(), [
          const v2.RecurringRulesData(
            id: 'rule',
            deleted: 0,
            updatedAt: 1,
            name: 'Netflix',
            envelopeId: 'envelope',
            frequency: 'monthly',
            dayOfMonth: 5,
            startDate: '2026-01-05',
            pricingMode: 'fixed',
          ),
        ]);
        expect(await newDb.select(newDb.payeeRules).get(), isEmpty);
      },
    );
  });
}
