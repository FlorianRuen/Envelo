import 'package:drift/drift.dart';
import 'package:envelo_core/envelo_core.dart';

import 'converters.dart';
import 'database.steps.dart';

part 'database.g.dart';

// Storage conventions (see docs/adr/0005-sync-and-encryption.md):
// - ids are UUID text, never auto-increments: records are created offline
//   on several devices;
// - rows are never deleted, only marked `deleted` (tombstones), so that sync
//   can spread deletions and a deleted recurring occurrence is not posted
//   again;
// - `updated_at` is milliseconds since epoch, for the future sync merge;
// - no foreign keys: synced rows may arrive in any order;
// - dates are ISO text, amounts are integer minor units in the budget's
//   currency.

/// Columns shared by every synced table.
mixin SyncedRow on Table {
  TextColumn get id => text()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Budget-wide settings. A single row (id 1) once setup is complete.
@DataClassName('BudgetSettingsRow')
class BudgetSettingsTable extends Table {
  @override
  String get tableName => 'budget_settings';

  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get currency => text()();
  IntColumn get periodStartDay => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('MemberRow')
class HouseholdMembers extends Table with SyncedRow {
  TextColumn get name => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

@DataClassName('IncomeRow')
class Incomes extends Table with SyncedRow {
  TextColumn get label => text()();
  TextColumn get memberId => text().nullable()();
  IntColumn get payDay => integer().nullable()();
  TextColumn get archivedOn =>
      text().map(const CalendarDateConverter()).nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// The payee key of the salary a bank import matched it with (schema 2,
  /// spec 0009, R29).
  TextColumn get payeeKey => text().nullable()();
}

@DataClassName('IncomeAmountRow')
@TableIndex(name: 'income_amounts_income', columns: {#incomeId})
class IncomeAmounts extends Table with SyncedRow {
  TextColumn get incomeId => text()();
  TextColumn get effectiveFrom => text().map(const CalendarDateConverter())();
  IntColumn get amountMinor => integer()();
}

@DataClassName('IncomeOverrideRow')
@TableIndex(name: 'income_overrides_income', columns: {#incomeId})
class IncomeOverrides extends Table with SyncedRow {
  TextColumn get incomeId => text()();
  TextColumn get periodStart => text().map(const CalendarDateConverter())();
  IntColumn get amountMinor => integer()();
}

@DataClassName('EnvelopeRow')
class Envelopes extends Table with SyncedRow {
  TextColumn get name => text()();
  TextColumn get icon => text().nullable()();
  IntColumn get color => integer().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  TextColumn get archivedOn =>
      text().map(const CalendarDateConverter()).nullable()();
}

@DataClassName('AllocationRow')
@TableIndex(name: 'allocations_envelope', columns: {#envelopeId})
class Allocations extends Table with SyncedRow {
  TextColumn get envelopeId => text()();
  TextColumn get effectiveFrom => text().map(const CalendarDateConverter())();
  IntColumn get amountMinor => integer()();
}

@DataClassName('TransactionRow')
@TableIndex(name: 'transactions_date', columns: {#date})
@TableIndex(name: 'transactions_rule', columns: {#recurringRuleId})
class Transactions extends Table with SyncedRow {
  TextColumn get date => text().map(const CalendarDateConverter())();
  IntColumn get amountMinor => integer()();

  /// `expense` or `refund`.
  TextColumn get kind => text()();
  TextColumn get envelopeId => text()();
  TextColumn get description => text().nullable()();
  TextColumn get recurringRuleId => text().nullable()();
  IntColumn get createdAt => integer()();
}

@DataClassName('RecurringRuleRow')
class RecurringRules extends Table with SyncedRow {
  TextColumn get name => text()();
  TextColumn get envelopeId => text()();

  /// `monthly` or `yearly`.
  TextColumn get frequency => text()();
  IntColumn get dayOfMonth => integer()();
  IntColumn get monthOfYear => integer().nullable()();
  TextColumn get startDate => text().map(const CalendarDateConverter())();
  TextColumn get endDate =>
      text().map(const CalendarDateConverter()).nullable()();

  /// `fixed` or `perMonth`.
  TextColumn get pricingMode => text()();

  /// The payee key of the bank lines a bank import matched it with (schema
  /// 2, spec 0009, R26, R27).
  TextColumn get payeeKey => text().nullable()();

  /// `directDebit`, `subscription` or `instalments` (schema 4, spec 0018,
  /// R1), in place of schema 3's `is_subscription`.
  TextColumn get kind => text().withDefault(const Constant('directDebit'))();

  /// The end of its commitment as entered (schema 3, spec 0011); read for
  /// subscriptions only.
  TextColumn get commitmentEnd =>
      text().map(const CalendarDateConverter()).nullable()();

  /// Its renewal term in months, 1, 3, 6, 12 or 24; null when it does not
  /// renew (schema 3, spec 0011).
  IntColumn get renewalMonths => integer().nullable()();
}

@DataClassName('RecurringPriceRow')
@TableIndex(name: 'recurring_prices_rule', columns: {#ruleId})
class RecurringPrices extends Table with SyncedRow {
  TextColumn get ruleId => text()();
  TextColumn get effectiveFrom => text().map(const CalendarDateConverter())();
  IntColumn get amountMinor => integer()();
}

/// Where a bank import places a payee's lines (schema 2, spec 0009, C6).
/// One live row per key: saving a rule for a key that has one replaces it.
@DataClassName('PayeeRuleRow')
class PayeeRules extends Table with SyncedRow {
  TextColumn get payeeKey => text()();
  TextColumn get envelopeId => text()();
}

@DriftDatabase(
  tables: [
    BudgetSettingsTable,
    HouseholdMembers,
    Incomes,
    IncomeAmounts,
    IncomeOverrides,
    Envelopes,
    Allocations,
    Transactions,
    RecurringRules,
    RecurringPrices,
    PayeeRules,
  ],
)
class EnveloDatabase extends _$EnveloDatabase {
  /// [executor] comes from the app (`drift_flutter`) or from tests
  /// (`NativeDatabase.memory()`).
  EnveloDatabase(super.executor);

  /// Bump on every schema change, with a migration step and a schema dump
  /// (`dart run drift_dev make-migrations`).
  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    onUpgrade: stepByStep(
      // Version 2 (spec 0009): payee rules, and the payee keys of incomes
      // and recurring rules. Existing rows get nulls.
      from1To2: (migrator, schema) async {
        await migrator.createTable(schema.payeeRules);
        await migrator.addColumn(schema.incomes, schema.incomes.payeeKey);
        await migrator.addColumn(
          schema.recurringRules,
          schema.recurringRules.payeeKey,
        );
      },
      // Version 3 (spec 0011): subscriptions. The rules of an envelope with
      // the icon `subscriptions` become subscriptions; the others are not.
      from2To3: (migrator, schema) async {
        final rules = schema.recurringRules;
        await migrator.addColumn(rules, rules.isSubscription);
        await migrator.addColumn(rules, rules.commitmentEnd);
        await migrator.addColumn(rules, rules.renewalMonths);
        await customStatement(
          'UPDATE recurring_rules SET is_subscription = 1 '
          'WHERE envelope_id IN '
          "(SELECT id FROM envelopes WHERE icon = 'subscriptions')",
        );
      },
      // Version 4 (spec 0018): the kind replaces the subscription flag. The
      // table is rebuilt without `is_subscription`; subscriptions stay
      // subscriptions, the other rules become direct debits, every other
      // column is kept.
      from3To4: (migrator, schema) async {
        final rules = schema.recurringRules;
        await migrator.alterTable(
          TableMigration(
            rules,
            columnTransformer: {
              rules.kind: const CustomExpression<String>(
                "CASE WHEN is_subscription = 1 THEN 'subscription' "
                "ELSE 'directDebit' END",
              ),
            },
            newColumns: [rules.kind],
          ),
        );
      },
    ),
  );
}
