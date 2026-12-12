// Started from `dart run drift_dev make-migrations`; uses package:test, as
// the rest of envelo_data.
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:envelo_data/src/database.dart';
import 'package:test/test.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;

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

  test('2 to 3 keeps recurring rules and flags those of a Subscriptions '
      'envelope', () async {
    v2.EnvelopesData envelope(String id, String? icon) => v2.EnvelopesData(
      id: id,
      deleted: 0,
      updatedAt: 1,
      name: id,
      icon: icon,
      sortOrder: 0,
      isDefault: 0,
    );
    v2.RecurringRulesData rule(String id, String envelopeId) =>
        v2.RecurringRulesData(
          id: id,
          deleted: 0,
          updatedAt: 1,
          name: id,
          envelopeId: envelopeId,
          frequency: 'monthly',
          dayOfMonth: 5,
          startDate: '2026-01-05',
          endDate: '2027-01-05',
          pricingMode: 'fixed',
          payeeKey: 'KEY $id',
        );
    v3.RecurringRulesData expected(
      String id,
      String envelopeId, {
      required int isSubscription,
    }) => v3.RecurringRulesData(
      id: id,
      deleted: 0,
      updatedAt: 1,
      name: id,
      envelopeId: envelopeId,
      frequency: 'monthly',
      dayOfMonth: 5,
      startDate: '2026-01-05',
      endDate: '2027-01-05',
      pricingMode: 'fixed',
      payeeKey: 'KEY $id',
      isSubscription: isSubscription,
    );
    await verifier.testWithDataIntegrity(
      oldVersion: 2,
      newVersion: 3,
      createOld: v2.DatabaseAtV2.new,
      createNew: v3.DatabaseAtV3.new,
      openTestedDatabase: EnveloDatabase.new,
      createItems: (batch, oldDb) {
        batch
          ..insert(oldDb.envelopes, envelope('streaming', 'subscriptions'))
          ..insert(oldDb.envelopes, envelope('phone', 'phone'))
          ..insert(oldDb.envelopes, envelope('misc', null))
          ..insert(oldDb.recurringRules, rule('netflix', 'streaming'))
          ..insert(oldDb.recurringRules, rule('spotify', 'streaming'))
          ..insert(oldDb.recurringRules, rule('mobile', 'phone'))
          ..insert(oldDb.recurringRules, rule('rent', 'misc'));
      },
      validateItems: (newDb) async {
        final rules = await (newDb.select(
          newDb.recurringRules,
        )..orderBy([(t) => OrderingTerm(expression: t.id)])).get();
        expect(rules, [
          expected('mobile', 'phone', isSubscription: 0),
          expected('netflix', 'streaming', isSubscription: 1),
          expected('rent', 'misc', isSubscription: 0),
          expected('spotify', 'streaming', isSubscription: 1),
        ]);
        expect(await newDb.select(newDb.envelopes).get(), hasLength(3));
      },
    );
  });
}
