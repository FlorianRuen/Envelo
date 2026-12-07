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
  });

  final BudgetSettings settings;

  /// Envelopes and incomes include archived ones; transactions, rules and
  /// the rest exclude deleted rows.
  final BudgetData data;

  final List<HouseholdMember> members;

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
  });

  final Currency currency;
  final int periodStartDay;

  /// Name of the envelope created for anything that fits nowhere else, in
  /// the person's language ("Divers", "Misc").
  final String defaultEnvelopeName;
  final List<MemberDraft> members;
  final List<EnvelopeDraft> envelopes;
  final List<RecurringRuleDraft> recurringRules;
}

final class MemberDraft {
  const MemberDraft({required this.name, this.incomes = const []});

  final String name;
  final List<IncomeDraft> incomes;
}

final class IncomeDraft {
  const IncomeDraft({required this.label, required this.amount, this.payDay});

  final String label;
  final Money amount;
  final int? payDay;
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
}
