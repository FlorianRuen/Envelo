import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../formatting/date_format.dart';
import '../../routing/router.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/eyebrow.dart';
import '../../widgets/fitted_label.dart';
import '../../widgets/hero_amount.dart';
import '../../widgets/money.dart';
import '../../widgets/person_avatar.dart';
import '../../widgets/pill.dart';
import '../../widgets/round_icon_button.dart';
import 'income_editor.dart';

/// People of the household and their incomes (spec 0008, R29 to R31): the
/// income of the period, then one card per person with their incomes, and
/// one for the incomes of no one in particular.
class HouseholdScreen extends ConsumerWidget {
  const HouseholdScreen({super.key});

  static Money? plannedAmount(
    BudgetSnapshot snapshot,
    String incomeId,
    BudgetPeriod period,
  ) => EffectiveSchedule([
    for (final a in snapshot.data.incomeAmounts)
      if (a.incomeId == incomeId) Effective(a.from, a.amount),
  ]).valueAt(period.end);

  static Money? receivedAmount(
    BudgetSnapshot snapshot,
    String incomeId,
    BudgetPeriod period,
  ) => snapshot.data.incomeOverrides
      .where((o) => o.incomeId == incomeId && o.periodStart == period.start)
      .lastOrNull
      ?.amount;

  /// Asks for a person's first name, to add them.
  Future<String?> _askName(BuildContext context) async {
    final name = await showDialog<Object>(
      context: context,
      builder: (context) =>
          _NameDialog(title: AppLocalizations.of(context).addPerson),
    );
    return name is String ? name : null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    if (snapshot == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final today = ref.watch(todayProvider);
    final period = snapshot.periodOf(today);
    final summary = BudgetEngine.summarize(snapshot.data, period, today: today);
    final repository = ref.read(repositoryProvider);
    final incomes = snapshot.data.incomes.where((i) => i.countsIn(period));
    final groups = <HouseholdMember?, List<Income>>{
      for (final member in snapshot.members) member: [],
    };
    for (final income in incomes) {
      final member = snapshot.members
          .where((m) => m.id == income.memberId)
          .firstOrNull;
      (groups[member] ??= []).add(income);
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.s,
            Space.screen,
            Space.xl,
          ),
          children: [
            Row(
              children: [
                RoundIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () => context.canPop()
                      ? context.pop()
                      : context.go(Routes.settings),
                ),
                const Spacer(),
                RoundIconButton(
                  icon: Icons.add_rounded,
                  tooltip: l10n.addPerson,
                  onPressed: () async {
                    final name = await _askName(context);
                    if (name != null) await repository.addMember(name);
                  },
                ),
              ],
            ),
            const SizedBox(height: Space.m),
            Semantics(
              header: true,
              child: FittedLabel(
                l10n.householdAndIncome,
                style: theme.textTheme.headlineLarge,
                alignment: AlignmentDirectional.centerStart,
              ),
            ),
            const SizedBox(height: Space.l),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow(l10n.incomeThisPeriod),
                    const SizedBox(height: Space.s),
                    HeroAmount(amount: summary.income, size: 40),
                  ],
                ),
              ),
            ),
            for (final MapEntry(key: member, value: memberIncomes)
                in groups.entries) ...[
              const SizedBox(height: Space.m),
              _PersonCard(
                member: member,
                incomes: memberIncomes,
                snapshot: snapshot,
                period: period,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

enum _PersonAction { remove }

/// A person (R30), as the household card of Settings: their initial, their
/// name, "Edit" (rename, remove), their incomes, and "Add income". With no
/// [member], the incomes of no one in particular.
class _PersonCard extends ConsumerWidget {
  const _PersonCard({
    required this.member,
    required this.incomes,
    required this.snapshot,
    required this.period,
  });

  final HouseholdMember? member;
  final List<Income> incomes;
  final BudgetSnapshot snapshot;
  final BudgetPeriod period;

  /// Renames or removes [member], from one dialog.
  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final member = this.member!;
    final repository = ref.read(repositoryProvider);
    final result = await showDialog<Object>(
      context: context,
      builder: (context) => _NameDialog(
        title: AppLocalizations.of(context).rename,
        initial: member.name,
        removable: true,
      ),
    );
    if (result == _PersonAction.remove) {
      await repository.removeMember(member.id);
    } else if (result is String) {
      await repository.renameMember(member.id, result);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final member = this.member;
    final pillBackground = theme.brightness == Brightness.dark
        ? colors.surfaceContainerHigh
        : colors.surfaceContainer;
    // At a very large text size, "Edit" goes under the name rather than
    // squeezing it (spec 0002, R22).
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final edit = member == null
        ? null
        : Pill(
            label: l10n.edit,
            icon: Icons.edit_rounded,
            background: pillBackground,
            onTap: () => _edit(context, ref),
          );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PersonAvatar(name: member?.name, radius: 24),
                const SizedBox(width: Space.m + 2),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      member?.name ?? l10n.noPerson,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                if (edit != null && !large) ...[
                  const SizedBox(width: Space.s),
                  edit,
                ],
              ],
            ),
            if (edit != null && large) edit,
            if (incomes.isNotEmpty) const SizedBox(height: Space.s),
            for (final income in incomes)
              _IncomeRow(income: income, snapshot: snapshot, period: period),
            const SizedBox(height: Space.s),
            Pill(
              label: l10n.addIncome,
              icon: Icons.add_rounded,
              background: pillBackground,
              onTap: () => showIncomeEditor(context, memberId: member?.id),
            ),
          ],
        ),
      ),
    );
  }
}

/// A person's first name: pops it trimmed (nothing when empty), or
/// [_PersonAction.remove] when [removable] and "Remove" is tapped.
class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    this.initial,
    this.removable = false,
  });

  final String title;
  final String? initial;
  final bool removable;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    Navigator.pop(context, name.isEmpty ? null : name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(labelText: l10n.firstName),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        if (widget.removable)
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context)
                  .extension<BudgetColors>()!
                  .overspent,
            ),
            onPressed: () => Navigator.pop(context, _PersonAction.remove),
            child: Text(l10n.remove),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.save)),
      ],
    );
  }
}

/// An income (R30): its label, "paid on the 25th", the amount planned this
/// period, and "Received 2,550 €" when an amount was entered. Opens the
/// income editor.
class _IncomeRow extends StatelessWidget {
  const _IncomeRow({
    required this.income,
    required this.snapshot,
    required this.period,
  });

  final Income income;
  final BudgetSnapshot snapshot;
  final BudgetPeriod period;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final planned =
        HouseholdScreen.plannedAmount(snapshot, income.id, period) ??
        Money.zero(snapshot.currency);
    final received = HouseholdScreen.receivedAmount(
      snapshot,
      income.id,
      period,
    );
    final details = [
      if (income.payDay != null)
        l10n.paidOnTheDay(formatDayOfMonth(context, income.payDay!)),
      if (received != null) l10n.receivedAmount(money(context, received)),
    ];
    final amount = Text(
      money(context, planned),
      maxLines: 1,
      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
    );
    // At a very large text size, the amount goes under the label.
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return InkWell(
      borderRadius: BorderRadius.circular(Radii.field),
      onTap: () => showIncomeEditor(
        context,
        income: income,
        planned: planned,
        received: received,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.s + 2),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    income.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (details.isNotEmpty)
                    Text(
                      details.join(' · '),
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    ),
                  if (large) amount,
                ],
              ),
            ),
            if (!large) ...[
              const SizedBox(width: Space.s),
              amount,
              const SizedBox(width: Space.xs),
              Icon(Icons.chevron_right_rounded, color: muted),
            ],
          ],
        ),
      ),
    );
  }
}
