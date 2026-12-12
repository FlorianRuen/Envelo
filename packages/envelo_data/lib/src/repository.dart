import 'package:drift/drift.dart';
import 'package:envelo_core/envelo_core.dart';

import 'database.dart';
import 'models.dart';

/// Reads and writes the budget. Every write is a single transaction; screens
/// watch [watchSnapshot] and update when anything changes.
class BudgetRepository {
  BudgetRepository(
    this._db, {
    DateTime Function()? now,
    String Function()? newId,
  }) : _now = now ?? DateTime.now,
       _newId = newId ?? EnveloIds.newId;

  final EnveloDatabase _db;
  final DateTime Function() _now;
  final String Function() _newId;

  int get _stamp => _now().millisecondsSinceEpoch;

  // ---------------------------------------------------------------------
  // Reading

  /// The whole budget, emitted again after every change. `null` until setup
  /// is complete.
  Stream<BudgetSnapshot?> watchSnapshot() => _db
      .customSelect('SELECT 1', readsFrom: _db.allTables.toSet())
      .watch()
      .asyncMap((_) => loadSnapshot());

  Future<BudgetSnapshot?> loadSnapshot() => _db.transaction(() async {
    final settingsRow = await _db
        .select(_db.budgetSettingsTable)
        .getSingleOrNull();
    if (settingsRow == null) return null;
    final settings = BudgetSettings(
      currency: Currency.fromCode(settingsRow.currency),
      periodRule: PeriodRule(settingsRow.periodStartDay),
    );
    final currency = settings.currency;
    Money money(int minor) => Money(minor, currency);

    final members =
        await (_db.select(_db.householdMembers)
              ..where((t) => t.deleted.not())
              ..orderBy([(t) => OrderingTerm(expression: t.sortOrder)]))
            .get();
    final incomes =
        await (_db.select(_db.incomes)
              ..where((t) => t.deleted.not())
              ..orderBy([(t) => OrderingTerm(expression: t.sortOrder)]))
            .get();
    final incomeAmounts = await (_db.select(
      _db.incomeAmounts,
    )..where((t) => t.deleted.not())).get();
    final incomeOverrides = await (_db.select(
      _db.incomeOverrides,
    )..where((t) => t.deleted.not())).get();
    final envelopes = await (_db.select(
      _db.envelopes,
    )..where((t) => t.deleted.not())).get();
    final allocations = await (_db.select(
      _db.allocations,
    )..where((t) => t.deleted.not())).get();
    final transactions = await _db.select(_db.transactions).get();
    final rules = await (_db.select(
      _db.recurringRules,
    )..where((t) => t.deleted.not())).get();
    final prices = await (_db.select(
      _db.recurringPrices,
    )..where((t) => t.deleted.not())).get();
    final payeeRules = await (_db.select(
      _db.payeeRules,
    )..where((t) => t.deleted.not())).get();

    final pricesByRule = <String, List<Effective<Money>>>{};
    for (final price in prices) {
      (pricesByRule[price.ruleId] ??= []).add(
        Effective(price.effectiveFrom, money(price.amountMinor)),
      );
    }

    return BudgetSnapshot(
      settings: settings,
      members: [
        for (final m in members) HouseholdMember(id: m.id, name: m.name),
      ],
      payeeRules: [
        for (final r in payeeRules)
          PayeeRule(payeeKey: r.payeeKey, envelopeId: r.envelopeId),
      ],
      data: BudgetData(
        currency: currency,
        periodRule: settings.periodRule,
        envelopes: [
          for (final e in envelopes)
            Envelope(
              id: e.id,
              name: e.name,
              icon: e.icon,
              color: e.color,
              sortOrder: e.sortOrder,
              isDefault: e.isDefault,
              archivedOn: e.archivedOn,
            ),
        ],
        allocations: [
          for (final a in allocations)
            Allocation(
              envelopeId: a.envelopeId,
              from: a.effectiveFrom,
              amount: money(a.amountMinor),
            ),
        ],
        incomes: [
          for (final i in incomes)
            Income(
              id: i.id,
              label: i.label,
              memberId: i.memberId,
              payDay: i.payDay,
              archivedOn: i.archivedOn,
              payeeKey: i.payeeKey,
            ),
        ],
        incomeAmounts: [
          for (final a in incomeAmounts)
            IncomeAmount(
              incomeId: a.incomeId,
              from: a.effectiveFrom,
              amount: money(a.amountMinor),
            ),
        ],
        incomeOverrides: [
          for (final o in incomeOverrides)
            IncomeOverride(
              incomeId: o.incomeId,
              periodStart: o.periodStart,
              amount: money(o.amountMinor),
            ),
        ],
        transactions: [
          for (final t in transactions)
            if (!t.deleted) _toTransaction(t, currency),
        ],
        dismissedOccurrenceIds: {
          for (final t in transactions)
            if (t.deleted && t.recurringRuleId != null) t.id,
        },
        recurringRules: [
          for (final r in rules)
            if (pricesByRule[r.id] case final rulePrices?)
              _toRule(r, rulePrices),
        ],
      ),
    );
  });

  static RecurringRule _toRule(
    RecurringRuleRow r,
    List<Effective<Money>> prices,
  ) => RecurringRule(
    id: r.id,
    name: r.name,
    envelopeId: r.envelopeId,
    frequency: RecurrenceFrequency.values.byName(r.frequency),
    dayOfMonth: r.dayOfMonth,
    monthOfYear: r.monthOfYear,
    startDate: r.startDate,
    endDate: r.endDate,
    pricingMode: PricingMode.values.byName(r.pricingMode),
    prices: prices,
    payeeKey: r.payeeKey,
    kind: RecurringKind.values.byName(r.kind),
    commitmentEnd: r.commitmentEnd,
    renewalMonths: r.renewalMonths,
  );

  static Transaction _toTransaction(TransactionRow row, Currency currency) =>
      Transaction(
        id: row.id,
        date: row.date,
        amount: Money(row.amountMinor, currency),
        envelopeId: row.envelopeId,
        kind: TransactionKind.values.byName(row.kind),
        description: row.description,
        recurringRuleId: row.recurringRuleId,
      );

  /// A transaction by id, including a deleted one (for undo).
  Future<Transaction?> transaction(String id) async {
    final settings = await _db.select(_db.budgetSettingsTable).getSingle();
    final row = await (_db.select(
      _db.transactions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null
        ? null
        : _toTransaction(row, Currency.fromCode(settings.currency));
  }

  // ---------------------------------------------------------------------
  // Setup

  /// Saves what the setup assistant collected, in one go. Allocations and
  /// incomes apply from the start of the period containing [today].
  Future<void> completeSetup(SetupPlan plan, {required CalendarDate today}) =>
      _db.transaction(() async {
        if (await _db.select(_db.budgetSettingsTable).getSingleOrNull() !=
            null) {
          throw StateError('The budget is already set up');
        }
        final periodStart = PeriodRule(plan.periodStartDay)
            .periodContaining(today)
            .start;

        await _db
            .into(_db.budgetSettingsTable)
            .insert(
              BudgetSettingsTableCompanion.insert(
                currency: plan.currency.code,
                periodStartDay: plan.periodStartDay,
                updatedAt: _stamp,
              ),
            );

        var incomeOrder = 0;
        for (final (index, member) in plan.members.indexed) {
          final memberId = _newId();
          await _db
              .into(_db.householdMembers)
              .insert(
                HouseholdMembersCompanion.insert(
                  id: memberId,
                  name: member.name,
                  sortOrder: Value(index),
                  updatedAt: _stamp,
                ),
              );
          for (final income in member.incomes) {
            await addIncome(
              label: income.label,
              amount: income.amount,
              from: periodStart,
              memberId: memberId,
              payDay: income.payDay,
              sortOrder: incomeOrder++,
              payeeKey: income.payeeKey,
            );
          }
        }

        final envelopeIds = <String, String>{};
        for (final (index, draft) in plan.envelopes.indexed) {
          envelopeIds[draft.name] = await createEnvelope(
            name: draft.name,
            icon: draft.icon,
            color: draft.color,
            allocation: draft.allocation,
            from: periodStart,
            sortOrder: index,
          );
        }
        final defaultId = await createEnvelope(
          name: plan.defaultEnvelopeName,
          icon: 'misc',
          allocation: plan.defaultAllocation ?? Money.zero(plan.currency),
          from: periodStart,
          sortOrder: plan.envelopes.length,
          isDefault: true,
        );

        for (final draft in plan.recurringRules) {
          final envelopeId =
              draft.envelopeId ?? envelopeIds[draft.envelopeName] ?? defaultId;
          await saveRecurringRule(
            draft,
            envelopeId: envelopeId,
            defaultStart: periodStart,
          );
        }

        for (final MapEntry(key: key, value: name) in plan.payeeRules.entries) {
          await savePayeeRule(key, envelopeIds[name] ?? defaultId);
        }
      });

  // ---------------------------------------------------------------------
  // Settings

  Future<void> setPeriodStartDay(int day) async {
    PeriodRule(day); // Validates.
    await _db
        .update(_db.budgetSettingsTable)
        .write(
          BudgetSettingsTableCompanion(
            periodStartDay: Value(day),
            updatedAt: Value(_stamp),
          ),
        );
  }

  // ---------------------------------------------------------------------
  // Household and incomes

  Future<String> addMember(String name) async {
    final id = _newId();
    final count = await _count(_db.householdMembers);
    await _db
        .into(_db.householdMembers)
        .insert(
          HouseholdMembersCompanion.insert(
            id: id,
            name: name,
            sortOrder: Value(count),
            updatedAt: _stamp,
          ),
        );
    return id;
  }

  Future<void> renameMember(String id, String name) =>
      (_db.update(_db.householdMembers)..where((t) => t.id.equals(id))).write(
        HouseholdMembersCompanion(name: Value(name), updatedAt: Value(_stamp)),
      );

  /// Removes a member. Their incomes stay, without a member.
  Future<void> removeMember(String id) => _db.transaction(() async {
    await (_db.update(
      _db.householdMembers,
    )..where((t) => t.id.equals(id))).write(
      HouseholdMembersCompanion(
        deleted: const Value(true),
        updatedAt: Value(_stamp),
      ),
    );
    await (_db.update(_db.incomes)..where((t) => t.memberId.equals(id))).write(
      IncomesCompanion(memberId: const Value(null), updatedAt: Value(_stamp)),
    );
  });

  Future<String> addIncome({
    required String label,
    required Money amount,
    required CalendarDate from,
    String? memberId,
    int? payDay,
    int? sortOrder,
    String? payeeKey,
  }) => _db.transaction(() async {
    final id = _newId();
    await _db
        .into(_db.incomes)
        .insert(
          IncomesCompanion.insert(
            id: id,
            label: label,
            memberId: Value(memberId),
            payDay: Value(payDay),
            sortOrder: Value(sortOrder ?? await _count(_db.incomes)),
            updatedAt: _stamp,
            payeeKey: Value(payeeKey),
          ),
        );
    await setIncomeAmount(id, from: from, amount: amount);
    return id;
  });

  Future<void> updateIncome(
    String id, {
    required String label,
    String? memberId,
    int? payDay,
  }) => (_db.update(_db.incomes)..where((t) => t.id.equals(id))).write(
    IncomesCompanion(
      label: Value(label),
      memberId: Value(memberId),
      payDay: Value(payDay),
      updatedAt: Value(_stamp),
    ),
  );

  /// The planned amount of an income from [from] onward (a raise).
  Future<void> setIncomeAmount(
    String incomeId, {
    required CalendarDate from,
    required Money amount,
  }) => _db.transaction(() async {
    await (_db.update(_db.incomeAmounts)..where(
          (t) =>
              t.incomeId.equals(incomeId) &
              t.effectiveFrom.equalsValue(from) &
              t.deleted.not(),
        ))
        .write(
          IncomeAmountsCompanion(
            deleted: const Value(true),
            updatedAt: Value(_stamp),
          ),
        );
    await _db
        .into(_db.incomeAmounts)
        .insert(
          IncomeAmountsCompanion.insert(
            id: _newId(),
            incomeId: incomeId,
            effectiveFrom: from,
            amountMinor: amount.minor,
            updatedAt: _stamp,
          ),
        );
  });

  /// The amount actually received in the period starting on [periodStart].
  /// `null` goes back to the planned amount.
  Future<void> setIncomeOverride(
    String incomeId, {
    required CalendarDate periodStart,
    required Money? amount,
  }) => _db.transaction(() async {
    await (_db.update(_db.incomeOverrides)..where(
          (t) =>
              t.incomeId.equals(incomeId) &
              t.periodStart.equalsValue(periodStart) &
              t.deleted.not(),
        ))
        .write(
          IncomeOverridesCompanion(
            deleted: const Value(true),
            updatedAt: Value(_stamp),
          ),
        );
    if (amount == null) return;
    await _db
        .into(_db.incomeOverrides)
        .insert(
          IncomeOverridesCompanion.insert(
            id: _newId(),
            incomeId: incomeId,
            periodStart: periodStart,
            amountMinor: amount.minor,
            updatedAt: _stamp,
          ),
        );
  });

  /// Stops counting an income in periods starting on or after [on].
  Future<void> archiveIncome(String id, {required CalendarDate? on}) =>
      (_db.update(_db.incomes)..where((t) => t.id.equals(id))).write(
        IncomesCompanion(archivedOn: Value(on), updatedAt: Value(_stamp)),
      );

  // ---------------------------------------------------------------------
  // Envelopes

  Future<String> createEnvelope({
    required String name,
    required Money allocation,
    required CalendarDate from,
    String? icon,
    int? color,
    int? sortOrder,
    bool isDefault = false,
  }) => _db.transaction(() async {
    final id = _newId();
    await _db
        .into(_db.envelopes)
        .insert(
          EnvelopesCompanion.insert(
            id: id,
            name: name,
            icon: Value(icon),
            color: Value(color),
            sortOrder: Value(sortOrder ?? await _count(_db.envelopes)),
            isDefault: Value(isDefault),
            updatedAt: _stamp,
          ),
        );
    await setAllocation(id, from: from, amount: allocation);
    return id;
  });

  Future<void> updateEnvelope(
    String id, {
    required String name,
    String? icon,
    int? color,
  }) => (_db.update(_db.envelopes)..where((t) => t.id.equals(id))).write(
    EnvelopesCompanion(
      name: Value(name),
      icon: Value(icon),
      color: Value(color),
      updatedAt: Value(_stamp),
    ),
  );

  /// The envelope's allocation from [from] onward. Earlier periods keep
  /// their amounts; a second change on the same date replaces the first.
  Future<void> setAllocation(
    String envelopeId, {
    required CalendarDate from,
    required Money amount,
  }) => _db.transaction(() async {
    await (_db.update(_db.allocations)..where(
          (t) =>
              t.envelopeId.equals(envelopeId) &
              t.effectiveFrom.equalsValue(from) &
              t.deleted.not(),
        ))
        .write(
          AllocationsCompanion(
            deleted: const Value(true),
            updatedAt: Value(_stamp),
          ),
        );
    await _db
        .into(_db.allocations)
        .insert(
          AllocationsCompanion.insert(
            id: _newId(),
            envelopeId: envelopeId,
            effectiveFrom: from,
            amountMinor: amount.minor,
            updatedAt: _stamp,
          ),
        );
  });

  /// Saves the display order: [orderedIds] first to last.
  Future<void> reorderEnvelopes(List<String> orderedIds) => _db.transaction(
    () async {
      for (final (index, id) in orderedIds.indexed) {
        await (_db.update(_db.envelopes)..where((t) => t.id.equals(id))).write(
          EnvelopesCompanion(sortOrder: Value(index), updatedAt: Value(_stamp)),
        );
      }
    },
  );

  /// Hides an envelope from periods starting on or after [on]; `null`
  /// restores it. The default envelope cannot be archived.
  Future<void> archiveEnvelope(String id, {required CalendarDate? on}) =>
      _db.transaction(() async {
        final row = await (_db.select(
          _db.envelopes,
        )..where((t) => t.id.equals(id))).getSingle();
        if (row.isDefault && on != null) {
          throw StateError('The default envelope cannot be archived');
        }
        await (_db.update(_db.envelopes)..where((t) => t.id.equals(id))).write(
          EnvelopesCompanion(archivedOn: Value(on), updatedAt: Value(_stamp)),
        );
      });

  // ---------------------------------------------------------------------
  // Transactions

  Future<String> addTransaction({
    required CalendarDate date,
    required Money amount,
    required String envelopeId,
    TransactionKind kind = TransactionKind.expense,
    String? description,
  }) async {
    _checkPositive(amount);
    final id = _newId();
    await _db
        .into(_db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: id,
            date: date,
            amountMinor: amount.minor,
            kind: kind.name,
            envelopeId: envelopeId,
            description: Value(_blankToNull(description)),
            createdAt: _stamp,
            updatedAt: _stamp,
          ),
        );
    return id;
  }

  /// Saves the edited fields of [transaction].
  Future<void> updateTransaction(Transaction transaction) async {
    _checkPositive(transaction.amount);
    await (_db.update(
      _db.transactions,
    )..where((t) => t.id.equals(transaction.id))).write(
      TransactionsCompanion(
        date: Value(transaction.date),
        amountMinor: Value(transaction.amount.minor),
        kind: Value(transaction.kind.name),
        envelopeId: Value(transaction.envelopeId),
        description: Value(_blankToNull(transaction.description)),
        updatedAt: Value(_stamp),
      ),
    );
  }

  /// Deletes a transaction. A deleted recurring occurrence is not posted
  /// again. [restoreTransaction] undoes it.
  Future<void> deleteTransaction(String id) => _setDeleted(id, deleted: true);

  Future<void> restoreTransaction(String id) => _setDeleted(id, deleted: false);

  Future<void> _setDeleted(String id, {required bool deleted}) =>
      (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          deleted: Value(deleted),
          updatedAt: Value(_stamp),
        ),
      );

  // ---------------------------------------------------------------------
  // Recurring operations

  /// Creates or updates a recurring rule and replaces its prices.
  ///
  /// When an existing rule changes, its new schedule starts after the period
  /// of its last posted occurrence (the next month for monthly rules, the
  /// next year for yearly ones), so moving a payment from the 5th to the 10th
  /// does not charge the same month twice.
  ///
  /// An instalment plan keeps its first payment date (spec 0018, Data): its
  /// day cannot change once started. A new total or number for a started
  /// plan also gives the payments already posted that still have the plan's
  /// amount their new one (R21), in the same database transaction.
  ///
  /// The commitment is saved for a subscription only (R6).
  Future<String> saveRecurringRule(
    RecurringRuleDraft draft, {
    String? envelopeId,
    CalendarDate? defaultStart,
  }) => _db.transaction(() async {
    final targetEnvelope = envelopeId ?? draft.envelopeId;
    if (targetEnvelope == null) {
      throw ArgumentError('A recurring rule needs an envelope');
    }
    final id = draft.id ?? _newId();
    var start = draft.startDate ?? defaultStart ?? draft.prices.first.from;
    final instalments = draft.kind == RecurringKind.instalments;
    final subscription = draft.kind == RecurringKind.subscription;

    if (draft.id != null && !instalments) {
      final lastPosted = await _lastOccurrenceDate(id);
      if (lastPosted != null) {
        final nextFree = draft.frequency == RecurrenceFrequency.monthly
            ? CalendarDate.clamped(lastPosted.year, lastPosted.month + 1, 1)
            : CalendarDate(lastPosted.year + 1, 1, 1);
        if (start < nextFree) start = nextFree;
      }
    }

    // Validates the rule before writing anything.
    final rule = RecurringRule(
      id: id,
      name: draft.name,
      envelopeId: targetEnvelope,
      frequency: draft.frequency,
      dayOfMonth: draft.dayOfMonth,
      monthOfYear: draft.monthOfYear,
      startDate: start,
      endDate: draft.endDate,
      pricingMode: draft.pricingMode,
      prices: draft.prices,
      kind: draft.kind,
      commitmentEnd: subscription ? draft.commitmentEnd : null,
      renewalMonths: subscription ? draft.renewalMonths : null,
    );

    if (instalments && draft.id != null) {
      await _repriceInstalments(rule);
    }

    await _db
        .into(_db.recurringRules)
        .insertOnConflictUpdate(
          RecurringRulesCompanion.insert(
            id: id,
            name: draft.name,
            envelopeId: targetEnvelope,
            frequency: draft.frequency.name,
            dayOfMonth: draft.dayOfMonth,
            monthOfYear: Value(draft.monthOfYear),
            startDate: start,
            endDate: Value(draft.endDate),
            pricingMode: draft.pricingMode.name,
            updatedAt: _stamp,
            payeeKey: draft.payeeKey == null
                ? const Value.absent()
                : Value(draft.payeeKey),
            kind: Value(draft.kind.name),
            commitmentEnd: Value(rule.commitmentEnd),
            renewalMonths: Value(rule.renewalMonths),
          ),
        );
    await (_db.update(
      _db.recurringPrices,
    )..where((t) => t.ruleId.equals(id) & t.deleted.not())).write(
      RecurringPricesCompanion(
        deleted: const Value(true),
        updatedAt: Value(_stamp),
      ),
    );
    for (final price in draft.prices) {
      await _db
          .into(_db.recurringPrices)
          .insert(
            RecurringPricesCompanion.insert(
              id: _newId(),
              ruleId: id,
              effectiveFrom: price.from,
              amountMinor: price.value.minor,
              updatedAt: _stamp,
            ),
          );
    }
    return id;
  });

  /// Gives the payments already posted of the instalment plan saved as
  /// [after] their new amount, when they still have the amount the plan
  /// had for them (spec 0018, R21). Nothing when it was not a plan.
  Future<void> _repriceInstalments(RecurringRule after) async {
    final row = await (_db.select(
      _db.recurringRules,
    )..where((t) => t.id.equals(after.id))).getSingleOrNull();
    if (row == null || row.deleted) return;
    final prices = await (_db.select(
      _db.recurringPrices,
    )..where((t) => t.ruleId.equals(after.id) & t.deleted.not())).get();
    if (prices.isEmpty) return;
    final currency = after.prices.changes.first.value.currency;
    final before = _toRule(row, [
      for (final p in prices)
        Effective(p.effectiveFrom, Money(p.amountMinor, currency)),
    ]);
    final posted =
        await (_db.select(_db.transactions)..where(
              (t) => t.recurringRuleId.equals(after.id) & t.deleted.not(),
            ))
            .get();
    final changes = InstalmentPlan.repriced(
      before: before,
      after: after,
      transactions: [for (final t in posted) _toTransaction(t, currency)],
    );
    for (final MapEntry(key: id, value: amount) in changes.entries) {
      await (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          amountMinor: Value(amount.minor),
          updatedAt: Value(_stamp),
        ),
      );
    }
  }

  // ---------------------------------------------------------------------
  // Bank import (spec 0009)

  /// Saves where a bank import places [payeeKey]'s lines (C6). A rule for
  /// the same key is replaced.
  Future<void> savePayeeRule(String payeeKey, String envelopeId) =>
      _savePayeeRule(payeeKey, envelopeId, null);

  Future<void> _savePayeeRule(
    String payeeKey,
    String envelopeId,
    ImportResultBuilder? result,
  ) => _db.transaction(() async {
    final old = await (_db.select(
      _db.payeeRules,
    )..where((t) => t.payeeKey.equals(payeeKey) & t.deleted.not())).get();
    for (final row in old) {
      await _tombstone(_db.payeeRules, row.id, result);
    }
    final id = _newId();
    await _db
        .into(_db.payeeRules)
        .insert(
          PayeeRulesCompanion.insert(
            id: id,
            payeeKey: payeeKey,
            envelopeId: envelopeId,
            updatedAt: _stamp,
          ),
        );
    result?.inserted(_db.payeeRules.actualTableName, id);
  });

  /// Applies what the review of a bank import ticked, in one transaction
  /// (R33). Allocations and income amounts change from the start of the
  /// period containing [today]; past periods keep theirs.
  Future<ImportResult> applyImport(
    ImportPlan plan, {
    required CalendarDate today,
  }) => _db.transaction(() async {
    final settings = await _db.select(_db.budgetSettingsTable).getSingle();
    final periodStart = PeriodRule(settings.periodStartDay)
        .periodContaining(today)
        .start;
    final result = ImportResultBuilder();

    final created = result.newEnvelopeIds;
    for (final MapEntry(key: planId, value: draft)
        in plan.newEnvelopes.entries) {
      final id = _newId();
      await _db
          .into(_db.envelopes)
          .insert(
            EnvelopesCompanion.insert(
              id: id,
              name: draft.name,
              icon: Value(draft.icon),
              color: Value(draft.color),
              sortOrder: Value(await _count(_db.envelopes)),
              updatedAt: _stamp,
            ),
          );
      result.inserted(_db.envelopes.actualTableName, id);
      created[planId] = id;
    }
    String envelope(String id) => isNewImportEnvelope(id)
        ? created[id] ??
              (throw ArgumentError(
                'The plan uses an envelope it does not create: $id',
              ))
        : id;

    for (final MapEntry(key: id, value: amount) in plan.allocations.entries) {
      final envelopeId = envelope(id);
      final old =
          await (_db.select(_db.allocations)..where(
                (t) =>
                    t.envelopeId.equals(envelopeId) &
                    t.effectiveFrom.equalsValue(periodStart) &
                    t.deleted.not(),
              ))
              .get();
      for (final row in old) {
        await _tombstone(_db.allocations, row.id, result);
      }
      final rowId = _newId();
      await _db
          .into(_db.allocations)
          .insert(
            AllocationsCompanion.insert(
              id: rowId,
              envelopeId: envelopeId,
              effectiveFrom: periodStart,
              amountMinor: amount.minor,
              updatedAt: _stamp,
            ),
          );
      result
        ..inserted(_db.allocations.actualTableName, rowId)
        ..allocationsChanged += created.containsKey(id) ? 0 : 1;
    }

    for (final draft in plan.newRecurringRules) {
      final id = await saveRecurringRule(
        draft,
        envelopeId: envelope(draft.envelopeId!),
      );
      result
        ..inserted(_db.recurringRules.actualTableName, id)
        ..recurringAdded += 1;
    }

    for (final change in plan.newPrices) {
      final rule = await (_db.select(
        _db.recurringRules,
      )..where((t) => t.id.equals(change.ruleId))).getSingle();
      result.undo.ruleKeys.putIfAbsent(rule.id, () => rule.payeeKey);
      await (_db.update(
        _db.recurringRules,
      )..where((t) => t.id.equals(change.ruleId))).write(
        RecurringRulesCompanion(
          payeeKey: Value(change.payeeKey),
          updatedAt: Value(_stamp),
        ),
      );
      final old =
          await (_db.select(_db.recurringPrices)..where(
                (t) =>
                    t.ruleId.equals(change.ruleId) &
                    t.effectiveFrom.equalsValue(change.from) &
                    t.deleted.not(),
              ))
              .get();
      for (final row in old) {
        await _tombstone(_db.recurringPrices, row.id, result);
      }
      final rowId = _newId();
      await _db
          .into(_db.recurringPrices)
          .insert(
            RecurringPricesCompanion.insert(
              id: rowId,
              ruleId: change.ruleId,
              effectiveFrom: change.from,
              amountMinor: change.amount.minor,
              updatedAt: _stamp,
            ),
          );
      result
        ..inserted(_db.recurringPrices.actualTableName, rowId)
        ..pricesChanged += 1;
    }

    for (final change in plan.incomeAmounts) {
      final income = await (_db.select(
        _db.incomes,
      )..where((t) => t.id.equals(change.incomeId))).getSingle();
      result.undo.incomeKeys.putIfAbsent(income.id, () => income.payeeKey);
      await (_db.update(
        _db.incomes,
      )..where((t) => t.id.equals(income.id))).write(
        IncomesCompanion(
          payeeKey: Value(change.payeeKey),
          updatedAt: Value(_stamp),
        ),
      );
      final old =
          await (_db.select(_db.incomeAmounts)..where(
                (t) =>
                    t.incomeId.equals(income.id) &
                    t.effectiveFrom.equalsValue(periodStart) &
                    t.deleted.not(),
              ))
              .get();
      for (final row in old) {
        await _tombstone(_db.incomeAmounts, row.id, result);
      }
      final rowId = _newId();
      await _db
          .into(_db.incomeAmounts)
          .insert(
            IncomeAmountsCompanion.insert(
              id: rowId,
              incomeId: income.id,
              effectiveFrom: periodStart,
              amountMinor: change.amount.minor,
              updatedAt: _stamp,
            ),
          );
      result
        ..inserted(_db.incomeAmounts.actualTableName, rowId)
        ..incomesUpdated += 1;
    }

    for (final income in plan.newIncomes) {
      final id = await addIncome(
        label: income.label,
        amount: income.amount,
        from: periodStart,
        memberId: income.memberId,
        payDay: income.payDay,
        payeeKey: income.payeeKey,
      );
      result
        ..inserted(_db.incomes.actualTableName, id)
        ..incomesAdded += 1;
    }

    for (final MapEntry(key: key, value: id) in plan.payeeRules.entries) {
      await _savePayeeRule(key, envelope(id), result);
      result.rulesSaved += 1;
    }
    return result.build();
  });

  /// Puts back what [applyImport] changed: rows it added are deleted, rows
  /// it replaced come back, payee keys are restored (R33).
  Future<void> undoImport(ImportUndo undo) => _db.transaction(() async {
    final tables = {for (final t in _db.allTables) t.actualTableName: t};
    Future<void> mark(
      String table,
      List<String> ids, {
      required bool deleted,
    }) async {
      if (ids.isEmpty) return;
      await _db.customUpdate(
        'UPDATE $table SET deleted = ?, updated_at = ? '
        'WHERE id IN (${List.filled(ids.length, '?').join(', ')})',
        variables: [
          Variable.withBool(deleted),
          Variable.withInt(_stamp),
          for (final id in ids) Variable.withString(id),
        ],
        updates: {tables[table]!},
      );
    }

    for (final MapEntry(key: table, value: ids) in undo.inserted.entries) {
      await mark(table, ids, deleted: true);
      // What was created with them: a new envelope's allocations, a new
      // rule's prices, a new income's amounts.
      final children = switch (table) {
        'envelopes' => ('allocations', 'envelope_id'),
        'recurring_rules' => ('recurring_prices', 'rule_id'),
        'incomes' => ('income_amounts', 'income_id'),
        _ => null,
      };
      if (children case (final child, final column)) {
        await _db.customUpdate(
          'UPDATE $child SET deleted = 1, updated_at = ? '
          'WHERE $column IN (${List.filled(ids.length, '?').join(', ')})',
          variables: [
            Variable.withInt(_stamp),
            for (final id in ids) Variable.withString(id),
          ],
          updates: {tables[child]!},
        );
      }
    }
    for (final MapEntry(key: table, value: ids) in undo.tombstoned.entries) {
      await mark(table, ids, deleted: false);
    }
    for (final MapEntry(key: id, value: key) in undo.incomeKeys.entries) {
      await (_db.update(_db.incomes)..where((t) => t.id.equals(id))).write(
        IncomesCompanion(payeeKey: Value(key), updatedAt: Value(_stamp)),
      );
    }
    for (final MapEntry(key: id, value: key) in undo.ruleKeys.entries) {
      await (_db.update(
        _db.recurringRules,
      )..where((t) => t.id.equals(id))).write(
        RecurringRulesCompanion(payeeKey: Value(key), updatedAt: Value(_stamp)),
      );
    }
  });

  Future<void> _tombstone(
    TableInfo<Table, Object?> table,
    String id,
    ImportResultBuilder? result,
  ) async {
    await _db.customUpdate(
      'UPDATE ${table.actualTableName} SET deleted = 1, updated_at = ? '
      'WHERE id = ?',
      variables: [Variable.withInt(_stamp), Variable.withString(id)],
      updates: {table},
    );
    result?.tombstoned(table.actualTableName, id);
  }

  /// Date of the last occurrence posted for [ruleId], deleted ones included.
  Future<CalendarDate?> _lastOccurrenceDate(String ruleId) async {
    final row =
        await (_db.select(_db.transactions)
              ..where((t) => t.recurringRuleId.equals(ruleId))
              ..orderBy([
                (t) =>
                    OrderingTerm(expression: t.date, mode: OrderingMode.desc),
              ])
              ..limit(1))
            .getSingleOrNull();
    return row?.date;
  }

  /// Stops a rule after [endDate] (a cancelled subscription). Occurrences
  /// already posted stay.
  Future<void> endRecurringRule(String id, {required CalendarDate endDate}) =>
      (_db.update(_db.recurringRules)..where((t) => t.id.equals(id))).write(
        RecurringRulesCompanion(
          endDate: Value(endDate),
          updatedAt: Value(_stamp),
        ),
      );

  /// Deletes a rule. Occurrences already posted stay in their envelope.
  Future<void> deleteRecurringRule(String id) =>
      (_db.update(_db.recurringRules)..where((t) => t.id.equals(id))).write(
        RecurringRulesCompanion(
          deleted: const Value(true),
          updatedAt: Value(_stamp),
        ),
      );

  /// Posts every recurring occurrence due on or before [today] that is not
  /// posted yet, including days the app was not opened. Safe to call at
  /// every launch. Returns how many were posted.
  Future<int> postDueOccurrences({required CalendarDate today}) =>
      _db.transaction(() async {
        final snapshot = await loadSnapshot();
        if (snapshot == null) return 0;
        final due = BudgetEngine.occurrencesToPost(snapshot.data, today: today);
        for (final transaction in due) {
          await _db
              .into(_db.transactions)
              .insert(
                TransactionsCompanion.insert(
                  id: transaction.id,
                  date: transaction.date,
                  amountMinor: transaction.amount.minor,
                  kind: transaction.kind.name,
                  envelopeId: transaction.envelopeId,
                  description: Value(transaction.description),
                  recurringRuleId: Value(transaction.recurringRuleId),
                  createdAt: _stamp,
                  updatedAt: _stamp,
                ),
                // Another device may have posted it already (same id).
                mode: InsertMode.insertOrIgnore,
              );
        }
        return due.length;
      });

  // ---------------------------------------------------------------------
  // Erasing

  /// Deletes every row of every table, in one transaction, as Reset
  /// everything does (spec 0014, R8, R10): if it fails, nothing is erased.
  ///
  /// Then runs `VACUUM`, so that the erased values do not stay readable in
  /// the free pages of the database file. The tables and the schema version
  /// stay: the database is as on a first launch, with no budget.
  Future<void> eraseEverything() async {
    await _db.transaction(() async {
      for (final table in _db.allTables) {
        await _db.delete(table).go();
      }
    });
    try {
      await _db.customStatement('VACUUM');
    } on Object {
      // The budget is erased already. VACUUM needs room for a copy of the
      // file and can fail on a full storage; SQLite reuses the free pages,
      // and a later VACUUM will compact them.
    }
  }

  // ---------------------------------------------------------------------

  Future<int> _count(TableInfo<Table, Object?> table) async {
    final count = countAll();
    final query = _db.selectOnly(table)..addColumns([count]);
    return (await query.getSingle()).read(count) ?? 0;
  }

  static String? _blankToNull(String? text) {
    final trimmed = text?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  static void _checkPositive(Money amount) {
    if (!amount.isPositive) {
      throw ArgumentError.value(amount, 'amount', 'must be positive');
    }
  }
}
