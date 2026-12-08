import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../widgets/money.dart';

/// People of the household and their incomes: planned amounts, raises, and
/// the amount actually received this period.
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

  Future<String?> _askName(BuildContext context, {String? initial}) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(text: initial);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(initial == null ? l10n.addPerson : l10n.rename),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: l10n.firstName),
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    controller.dispose();
    final trimmed = name?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    if (snapshot == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final period = snapshot.periodOf(ref.watch(todayProvider));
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
      appBar: AppBar(title: Text(l10n.householdAndIncome)),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.person_add_outlined),
        label: Text(l10n.addPerson),
        onPressed: () async {
          final name = await _askName(context);
          if (name != null) await repository.addMember(name);
        },
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          for (final MapEntry(key: member, value: memberIncomes)
              in groups.entries) ...[
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(
                member?.name ?? l10n.noPerson,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              trailing: member == null
                  ? null
                  : PopupMenuButton<String>(
                      onSelected: (action) async {
                        if (action == 'rename') {
                          final name = await _askName(
                            context,
                            initial: member.name,
                          );
                          if (name != null) {
                            await repository.renameMember(member.id, name);
                          }
                        } else {
                          await repository.removeMember(member.id);
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'rename',
                          child: Text(l10n.rename),
                        ),
                        PopupMenuItem(
                          value: 'remove',
                          child: Text(l10n.remove),
                        ),
                      ],
                    ),
            ),
            for (final income in memberIncomes)
              _IncomeTile(income: income, snapshot: snapshot, period: period),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 56),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  icon: const Icon(Icons.add),
                  label: Text(l10n.addIncome),
                  onPressed: () =>
                      showIncomeEditor(context, memberId: member?.id),
                ),
              ),
            ),
            const Divider(),
          ],
        ],
      ),
    );
  }
}

class _IncomeTile extends StatelessWidget {
  const _IncomeTile({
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
    final planned =
        HouseholdScreen.plannedAmount(snapshot, income.id, period) ??
        Money.zero(snapshot.currency);
    final received = HouseholdScreen.receivedAmount(
      snapshot,
      income.id,
      period,
    );
    return ListTile(
      contentPadding: const EdgeInsetsDirectional.only(start: 56, end: 16),
      title: Text(income.label),
      subtitle: Text(
        [
          if (income.payDay != null) l10n.paidOnDay(income.payDay!),
          if (received != null)
            l10n.receivedThisPeriod(money(context, received)),
        ].join(' · '),
      ),
      trailing: Text(
        money(context, planned),
        style: Theme.of(context).textTheme.titleSmall,
      ),
      onTap: () => showIncomeEditor(
        context,
        income: income,
        planned: planned,
        received: received,
      ),
    );
  }
}

Future<void> showIncomeEditor(
  BuildContext context, {
  Income? income,
  String? memberId,
  Money? planned,
  Money? received,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _IncomeEditor(
    income: income,
    memberId: memberId,
    planned: planned,
    received: received,
  ),
);

class _IncomeEditor extends ConsumerStatefulWidget {
  const _IncomeEditor({
    this.income,
    this.memberId,
    this.planned,
    this.received,
  });

  final Income? income;
  final String? memberId;
  final Money? planned;
  final Money? received;

  @override
  ConsumerState<_IncomeEditor> createState() => _IncomeEditorState();
}

class _IncomeEditorState extends ConsumerState<_IncomeEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _label = TextEditingController(text: widget.income?.label);
  final _planned = TextEditingController();
  final _received = TextEditingController();
  late int? _payDay = widget.income?.payDay;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _planned.text = amountInputText(context, widget.planned);
    _received.text = amountInputText(context, widget.received);
    if (widget.income == null) {
      _label.text = AppLocalizations.of(context).salary;
    }
  }

  @override
  void dispose() {
    _label.dispose();
    _planned.dispose();
    _received.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final snapshot = ref.read(snapshotProvider).value!;
    final period = snapshot.periodOf(ref.read(todayProvider));
    final repository = ref.read(repositoryProvider);
    final planned = Money.tryParse(_planned.text, snapshot.currency)!;
    final receivedText = _received.text.trim();
    final received = receivedText.isEmpty
        ? null
        : Money.tryParse(receivedText, snapshot.currency);
    final income = widget.income;

    if (income == null) {
      final id = await repository.addIncome(
        label: _label.text.trim(),
        amount: planned,
        from: period.start,
        memberId: widget.memberId,
        payDay: _payDay,
      );
      if (received != null) {
        await repository.setIncomeOverride(
          id,
          periodStart: period.start,
          amount: received,
        );
      }
    } else {
      await repository.updateIncome(
        income.id,
        label: _label.text.trim(),
        memberId: income.memberId,
        payDay: _payDay,
      );
      if (planned != widget.planned) {
        await repository.setIncomeAmount(
          income.id,
          from: period.start,
          amount: planned,
        );
      }
      if (received != widget.received) {
        await repository.setIncomeOverride(
          income.id,
          periodStart: period.start,
          amount: received,
        );
      }
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _archive() async {
    final snapshot = ref.read(snapshotProvider).value!;
    final period = snapshot.periodOf(ref.read(todayProvider));
    await ref
        .read(repositoryProvider)
        .archiveIncome(widget.income!.id, on: period.start);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final currency = ref.watch(snapshotProvider).value!.currency;
    String? validateOptional(String? text) {
      if ((text ?? '').trim().isEmpty) return null;
      final value = Money.tryParse(text!, currency);
      return value == null || value.isNegative ? l10n.amountInvalid : null;
    }

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.income == null ? l10n.addIncome : l10n.editIncome,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _label,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l10n.name),
                validator: (text) =>
                    (text ?? '').trim().isEmpty ? l10n.nameRequired : null,
              ),
              const SizedBox(height: 16),
              AmountField(
                controller: _planned,
                currency: currency,
                label: l10n.plannedAmount,
                validator: (text) {
                  final value = Money.tryParse(text ?? '', currency);
                  return value == null || value.isNegative
                      ? l10n.amountInvalid
                      : null;
                },
              ),
              const SizedBox(height: 4),
              Text(l10n.plannedAmountHint, style: theme.textTheme.bodySmall),
              const SizedBox(height: 16),
              AmountField(
                controller: _received,
                currency: currency,
                label: l10n.receivedAmountOptional,
                validator: validateOptional,
              ),
              const SizedBox(height: 4),
              Text(l10n.receivedAmountHint, style: theme.textTheme.bodySmall),
              const SizedBox(height: 16),
              DropdownButtonFormField<int?>(
                isExpanded: true,
                initialValue: _payDay,
                decoration: InputDecoration(labelText: l10n.payDay),
                items: [
                  DropdownMenuItem(child: Text(l10n.notSet)),
                  for (var day = 1; day <= 31; day++)
                    DropdownMenuItem(value: day, child: Text('$day')),
                ],
                onChanged: (day) => setState(() => _payDay = day),
              ),
              const SizedBox(height: 24),
              FilledButton(onPressed: _save, child: Text(l10n.save)),
              if (widget.income != null) ...[
                const SizedBox(height: 8),
                TextButton(onPressed: _archive, child: Text(l10n.stopIncome)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
