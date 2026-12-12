import 'package:envelo_core/envelo_core.dart';

/// Budget-wide settings chosen at setup.
final class BudgetSettings {
  const BudgetSettings({required this.currency, required this.periodRule});

  /// One currency per budget (docs/adr/0002-money-and-dates.md).
  final Currency currency;
  final PeriodRule periodRule;
}

/// Everything stored, ready for the engine and the screens.
final class BudgetSnapshot {
  const BudgetSnapshot({
    required this.settings,
    required this.data,
    required this.members,
    this.payeeRules = const [],
  });

  final BudgetSettings settings;

  /// Envelopes and incomes include archived ones; transactions, rules and
  /// the rest exclude deleted rows.
  final BudgetData data;

  final List<HouseholdMember> members;

  /// Where a bank import places each payee (spec 0009, C6).
  final List<PayeeRule> payeeRules;

  Currency get currency => settings.currency;
  PeriodRule get periodRule => settings.periodRule;

  /// The period containing [date].
  BudgetPeriod periodOf(CalendarDate date) =>
      settings.periodRule.periodContaining(date);

  Envelope? envelope(String id) =>
      data.envelopes.where((e) => e.id == id).firstOrNull;

  /// The envelope that cannot be deleted ("Misc").
  Envelope get defaultEnvelope => data.envelopes.firstWhere(
    (e) => e.isDefault,
    orElse: () => throw StateError('The budget has no default envelope'),
  );
}

/// What the setup assistant collected.
final class SetupPlan {
  const SetupPlan({
    required this.currency,
    required this.periodStartDay,
    required this.defaultEnvelopeName,
    this.members = const [],
    this.envelopes = const [],
    this.recurringRules = const [],
    this.payeeRules = const {},
    this.defaultAllocation,
  });

  final Currency currency;
  final int periodStartDay;

  /// Name of the envelope created for anything that fits nowhere else, in
  /// the person's language ("Divers", "Misc").
  final String defaultEnvelopeName;

  /// Its allocation: 0 unless a quick start from a bank export proposed
  /// one (spec 0009, R36).
  final Money? defaultAllocation;
  final List<MemberDraft> members;
  final List<EnvelopeDraft> envelopes;
  final List<RecurringRuleDraft> recurringRules;

  /// Payee rules from a quick start from a bank export (spec 0009, R37):
  /// payee key to the name of an envelope of [envelopes], or to
  /// [defaultEnvelopeName].
  final Map<String, String> payeeRules;
}

final class MemberDraft {
  const MemberDraft({required this.name, this.incomes = const []});

  final String name;
  final List<IncomeDraft> incomes;
}

final class IncomeDraft {
  const IncomeDraft({
    required this.label,
    required this.amount,
    this.payDay,
    this.payeeKey,
  });

  final String label;
  final Money amount;
  final int? payDay;

  /// Set when it comes from a bank import's salary (spec 0009, R29).
  final String? payeeKey;
}

final class EnvelopeDraft {
  const EnvelopeDraft({
    required this.name,
    required this.allocation,
    this.icon,
    this.color,
  });

  final String name;
  final Money allocation;
  final String? icon;
  final int? color;
}

/// A recurring rule to create or update. [envelopeName] is used only during
/// setup, when envelopes do not have ids yet; otherwise set [envelopeId].
final class RecurringRuleDraft {
  const RecurringRuleDraft({
    required this.name,
    required this.frequency,
    required this.dayOfMonth,
    required this.prices,
    this.id,
    this.envelopeId,
    this.envelopeName,
    this.monthOfYear,
    this.startDate,
    this.endDate,
    this.pricingMode = PricingMode.fixed,
    this.payeeKey,
    this.kind = RecurringKind.directDebit,
    this.commitmentEnd,
    this.renewalMonths,
  }) : assert(envelopeId != null || envelopeName != null);

  /// `null` to create a rule.
  final String? id;
  final String name;
  final String? envelopeId;
  final String? envelopeName;
  final RecurrenceFrequency frequency;
  final int dayOfMonth;
  final int? monthOfYear;

  /// First day an occurrence can fall on. During setup, defaults to the
  /// start of the current period, so payments already made this period are
  /// counted.
  final CalendarDate? startDate;
  final CalendarDate? endDate;
  final PricingMode pricingMode;
  final List<Effective<Money>> prices;

  /// Set when it comes from a bank import (spec 0009, R27). Kept as it is
  /// when null and the rule exists.
  final String? payeeKey;

  /// Direct debit, subscription or instalments (spec 0018, R1). The
  /// commitment is saved for a subscription only (R6).
  final RecurringKind kind;
  final CalendarDate? commitmentEnd;
  final int? renewalMonths;
}

/// What a bank import applies to an existing budget, as ticked on its
/// review (spec 0009, R33). Envelope ids may be keys of [newEnvelopes]
/// ([newWithdrawalsEnvelopeId] and the others of [newImportEnvelopes]),
/// for the envelopes it creates.
final class ImportPlan {
  const ImportPlan({
    this.allocations = const {},
    this.newEnvelopes = const {},
    this.newRecurringRules = const [],
    this.newPrices = const [],
    this.incomeAmounts = const [],
    this.newIncomes = const [],
    this.payeeRules = const {},
  });

  /// Envelope id to its new allocation, from the current period (R24).
  final Map<String, Money> allocations;

  /// The envelopes to create (spec 0009, R15; spec 0010, R10), by the id
  /// the plan uses for them until they exist; their allocations are in
  /// [allocations] under the same ids.
  final Map<String, EnvelopeDraft> newEnvelopes;

  /// New recurring operations (R27), with their payee keys.
  final List<RecurringRuleDraft> newRecurringRules;

  /// New prices of existing recurring operations (R26).
  final List<ImportPriceChange> newPrices;

  /// New planned amounts of existing incomes, from the current period
  /// (R29).
  final List<ImportIncomeChange> incomeAmounts;

  /// New incomes (R29).
  final List<ImportNewIncome> newIncomes;

  /// Payee key to envelope id (R19, C6).
  final Map<String, String> payeeRules;
}

final class ImportPriceChange {
  const ImportPriceChange({
    required this.ruleId,
    required this.from,
    required this.amount,
    required this.payeeKey,
  });

  final String ruleId;
  final CalendarDate from;
  final Money amount;
  final String payeeKey;
}

final class ImportIncomeChange {
  const ImportIncomeChange({
    required this.incomeId,
    required this.amount,
    required this.payeeKey,
  });

  final String incomeId;
  final Money amount;
  final String payeeKey;
}

final class ImportNewIncome {
  const ImportNewIncome({
    required this.label,
    required this.amount,
    required this.payeeKey,
    this.memberId,
    this.payDay,
  });

  final String label;
  final Money amount;
  final String payeeKey;
  final String? memberId;
  final int? payDay;
}

/// What applying an import did, for its summary, and how to undo it
/// (R33). Kept in memory only, while the summary is shown.
final class ImportResult {
  ImportResult._({
    required this.allocationsChanged,
    required this.recurringAdded,
    required this.pricesChanged,
    required this.incomesAdded,
    required this.incomesUpdated,
    required this.rulesSaved,
    required this.newEnvelopeIds,
    required this.undo,
  });

  final int allocationsChanged;
  final int recurringAdded;
  final int pricesChanged;
  final int incomesAdded;
  final int incomesUpdated;
  final int rulesSaved;

  /// The envelopes created: the plan's id of each to its real id.
  final Map<String, String> newEnvelopeIds;

  final ImportUndo undo;
}

/// The rows an import added and the ones it replaced, to put them back.
final class ImportUndo {
  ImportUndo._();

  /// Table name to ids of rows inserted.
  final Map<String, List<String>> inserted = {};

  /// Table name to ids of rows marked deleted.
  final Map<String, List<String>> tombstoned = {};

  /// Income or recurring rule id to its payee key before the import.
  final Map<String, String?> incomeKeys = {};
  final Map<String, String?> ruleKeys = {};

  void _add(Map<String, List<String>> map, String table, String id) =>
      (map[table] ??= []).add(id);
}

/// Builds the result of an import; used by the repository only.
final class ImportResultBuilder {
  final undo = ImportUndo._();
  int allocationsChanged = 0;
  int recurringAdded = 0;
  int pricesChanged = 0;
  int incomesAdded = 0;
  int incomesUpdated = 0;
  int rulesSaved = 0;
  final Map<String, String> newEnvelopeIds = {};

  void inserted(String table, String id) => undo._add(undo.inserted, table, id);
  void tombstoned(String table, String id) =>
      undo._add(undo.tombstoned, table, id);

  ImportResult build() => ImportResult._(
    allocationsChanged: allocationsChanged,
    recurringAdded: recurringAdded,
    pricesChanged: pricesChanged,
    incomesAdded: incomesAdded,
    incomesUpdated: incomesUpdated,
    rulesSaved: rulesSaved,
    newEnvelopeIds: Map.unmodifiable(newEnvelopeIds),
    undo: undo,
  );
}
