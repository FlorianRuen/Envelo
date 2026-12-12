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
import 'generated/schema_v4.dart' as v4;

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

  test('3 to 4: subscriptions stay subscriptions, the other rules become '
      'direct debits, every column, price and transaction kept', () async {
    // Spec 0018, "Migration": Netflix (subscription, no commitment), Phone
    // plan (subscription, committed until 25 June 2027) and Rent.
    v3.RecurringRulesData rule(
      String id, {
      required int isSubscription,
      String? commitmentEnd,
      int? renewalMonths,
    }) => v3.RecurringRulesData(
      id: id,
      deleted: 0,
      updatedAt: 7,
      name: 'Name $id',
      envelopeId: 'envelope $id',
      frequency: id == 'rent' ? 'yearly' : 'monthly',
      dayOfMonth: 25,
      monthOfYear: id == 'rent' ? 3 : null,
      startDate: '2026-01-25',
      endDate: id == 'netflix' ? '2027-12-25' : null,
      pricingMode: id == 'phone' ? 'perMonth' : 'fixed',
      payeeKey: 'KEY $id',
      isSubscription: isSubscription,
      commitmentEnd: commitmentEnd,
      renewalMonths: renewalMonths,
    );
    v4.RecurringRulesData expected(
      String id, {
      required String kind,
      String? commitmentEnd,
      int? renewalMonths,
    }) => v4.RecurringRulesData(
      id: id,
      deleted: 0,
      updatedAt: 7,
      name: 'Name $id',
      envelopeId: 'envelope $id',
      frequency: id == 'rent' ? 'yearly' : 'monthly',
      dayOfMonth: 25,
      monthOfYear: id == 'rent' ? 3 : null,
      startDate: '2026-01-25',
      endDate: id == 'netflix' ? '2027-12-25' : null,
      pricingMode: id == 'phone' ? 'perMonth' : 'fixed',
      payeeKey: 'KEY $id',
      kind: kind,
      commitmentEnd: commitmentEnd,
      renewalMonths: renewalMonths,
    );
    const price = v3.RecurringPricesData(
      id: 'price',
      deleted: 0,
      updatedAt: 3,
      ruleId: 'phone',
      effectiveFrom: '2026-01-25',
      amountMinor: 1599,
    );
    const transaction = v3.TransactionsData(
      id: 'posted',
      deleted: 0,
      updatedAt: 4,
      date: '2026-11-25',
      amountMinor: 1599,
      kind: 'expense',
      envelopeId: 'envelope phone',
      description: 'Phone plan',
      recurringRuleId: 'phone',
      createdAt: 5,
    );
    await verifier.testWithDataIntegrity(
      oldVersion: 3,
      newVersion: 4,
      createOld: v3.DatabaseAtV3.new,
      createNew: v4.DatabaseAtV4.new,
      openTestedDatabase: EnveloDatabase.new,
      createItems: (batch, oldDb) {
        batch
          ..insert(oldDb.recurringRules, rule('netflix', isSubscription: 1))
          ..insert(
            oldDb.recurringRules,
            rule(
              'phone',
              isSubscription: 1,
              commitmentEnd: '2027-06-25',
              renewalMonths: 12,
            ),
          )
          ..insert(oldDb.recurringRules, rule('rent', isSubscription: 0))
          ..insert(oldDb.recurringPrices, price)
          ..insert(oldDb.transactions, transaction);
      },
      validateItems: (newDb) async {
        final rules = await (newDb.select(
          newDb.recurringRules,
        )..orderBy([(t) => OrderingTerm(expression: t.id)])).get();
        expect(rules, [
          expected('netflix', kind: 'subscription'),
          expected(
            'phone',
            kind: 'subscription',
            commitmentEnd: '2027-06-25',
            renewalMonths: 12,
          ),
          expected('rent', kind: 'directDebit'),
        ]);
        expect(await newDb.select(newDb.recurringPrices).get(), [
          const v4.RecurringPricesData(
            id: 'price',
            deleted: 0,
            updatedAt: 3,
            ruleId: 'phone',
            effectiveFrom: '2026-01-25',
            amountMinor: 1599,
          ),
        ]);
        expect(await newDb.select(newDb.transactions).get(), [
          const v4.TransactionsData(
            id: 'posted',
            deleted: 0,
            updatedAt: 4,
            date: '2026-11-25',
            amountMinor: 1599,
            kind: 'expense',
            envelopeId: 'envelope phone',
            description: 'Phone plan',
            recurringRuleId: 'phone',
            createdAt: 5,
          ),
        ]);
        final columns = await newDb
            .customSelect('PRAGMA table_info(recurring_rules)')
            .get();
        expect(
          columns.map((c) => c.read<String>('name')),
          isNot(contains('is_subscription')),
        );
      },
    );
  });

  test('3 to 4 through the app: the rules load with their kind', () async {
    final schema = await verifier.schemaAt(3);
    final old = v3.DatabaseAtV3(schema.newConnection());
    await old.batch((batch) {
      batch
        ..insert(
          old.recurringRules,
          const v3.RecurringRulesData(
            id: 'phone',
            deleted: 0,
            updatedAt: 1,
            name: 'Phone plan',
            envelopeId: 'subs',
            frequency: 'monthly',
            dayOfMonth: 25,
            startDate: '2026-01-25',
            pricingMode: 'fixed',
            isSubscription: 1,
            commitmentEnd: '2027-06-25',
          ),
        )
        ..insert(
          old.recurringRules,
          const v3.RecurringRulesData(
            id: 'rent',
            deleted: 0,
            updatedAt: 1,
            name: 'Rent',
            envelopeId: 'home',
            frequency: 'monthly',
            dayOfMonth: 1,
            startDate: '2026-01-01',
            pricingMode: 'fixed',
            isSubscription: 0,
          ),
        );
    });
    await old.close();

    final db = EnveloDatabase(schema.newConnection());
    final rules = {
      for (final row in await db.select(db.recurringRules).get()) row.name: row,
    };
    expect(rules['Phone plan']!.kind, 'subscription');
    expect(rules['Phone plan']!.commitmentEnd?.toString(), '2027-06-25');
    expect(rules['Rent']!.kind, 'directDebit');
    await db.close();
  });
}
