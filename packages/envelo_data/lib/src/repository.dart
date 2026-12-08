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
              RecurringRule(
                id: r.id,
                name: r.name,
                envelopeId: r.envelopeId,
                frequency: RecurrenceFrequency.values.byName(r.frequency),
                dayOfMonth: r.dayOfMonth,
                monthOfYear: r.monthOfYear,
                startDate: r.startDate,
                endDate: r.endDate,
                pricingMode: PricingMode.values.byName(r.pricingMode),
                prices: rulePrices,
              ),
        ],
      ),
    );
  });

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
          allocation: Money.zero(plan.currency),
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

    if (draft.id != null) {
      final lastPosted = await _lastOccurrenceDate(id);
      if (lastPosted != null) {
        final nextFree = draft.frequency == RecurrenceFrequency.monthly
            ? CalendarDate.clamped(lastPosted.year, lastPosted.month + 1, 1)
            : CalendarDate(lastPosted.year + 1, 1, 1);
        if (start < nextFree) start = nextFree;
      }
    }

    // Validates the rule before writing anything.
    RecurringRule(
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
    );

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
