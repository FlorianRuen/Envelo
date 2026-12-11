import 'package:envelo_core/envelo_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/editor_header.dart';
import '../../widgets/eyebrow.dart';
import '../../widgets/fitted_label.dart';
import '../../widgets/large_amount_field.dart';
import '../../widgets/money.dart';
import '../../widgets/pill_strip.dart';

/// Opens the income editor full height, above the navigation (spec 0008,
/// R32): a new income of [memberId] (`null`: no one in particular), or
/// [income] with its [planned] amount and the amount [received] this
/// period.
Future<void> showIncomeEditor(
  BuildContext context, {
  Income? income,
  String? memberId,
  Money? planned,
  Money? received,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => IncomeEditor(
      income: income,
      memberId: memberId,
      planned: planned,
      received: received,
    ),
  ),
);

/// The name, the planned amount, the amount received this period, the pay
/// day; "Stop counting this income" when editing (R32).
class IncomeEditor extends ConsumerStatefulWidget {
  const IncomeEditor({
    this.income,
    this.memberId,
    this.planned,
    this.received,
    super.key,
  });

  final Income? income;
  final String? memberId;
  final Money? planned;
  final Money? received;

  @override
  ConsumerState<IncomeEditor> createState() => _IncomeEditorState();
}

class _IncomeEditorState extends ConsumerState<IncomeEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _label = TextEditingController(text: widget.income?.label);
  final _planned = TextEditingController();
  final _received = TextEditingController();
  late int? _payDay = widget.income?.payDay;
  bool _initialized = false;

  bool get _editing => widget.income != null;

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

  /// Not counted from the current period on, as today.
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
    final snapshot = ref.watch(snapshotProvider).value;
    if (snapshot == null) return const Scaffold();
    final currency = snapshot.currency;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    String? validateOptional(String? text) {
      if ((text ?? '').trim().isEmpty) return null;
      final value = Money.tryParse(text!, currency);
      return value == null || value.isNegative ? l10n.amountInvalid : null;
    }

    Widget group(String title) => Padding(
      padding: const EdgeInsets.only(top: Space.xl, bottom: Space.s),
      child: Eyebrow(title),
    );

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.s,
              Space.screen,
              Space.l,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EditorHeader(
                  title: _editing ? l10n.editIncome : l10n.addIncome,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(
                      top: Space.xl,
                      bottom: Space.l,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _label,
                          textCapitalization: TextCapitalization.sentences,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          decoration: InputDecoration(labelText: l10n.name),
                          validator: (text) => (text ?? '').trim().isEmpty
                              ? l10n.nameRequired
                              : null,
                        ),
                        group(l10n.perMonthEyebrow),
                        LargeAmountField(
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
                        const SizedBox(height: Space.s),
                        Text(l10n.plannedAmountHint, style: muted),
                        group(l10n.receivedAmountOptional),
                        LargeAmountField(
                          controller: _received,
                          currency: currency,
                          label: l10n.receivedAmountOptional,
                          validator: validateOptional,
                        ),
                        const SizedBox(height: Space.s),
                        Text(l10n.receivedAmountHint, style: muted),
                        group(l10n.payDayEyebrow),
                        PillStrip<int?>(
                          values: [
                            null,
                            for (var day = 1; day <= 31; day++) day,
                          ],
                          selected: _payDay,
                          labelOf: (day) => day == null ? l10n.notSet : '$day',
                          onSelected: (day) => setState(() => _payDay = day),
                        ),
                        if (_editing) ...[
                          const SizedBox(height: Space.xl),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: theme
                                  .extension<BudgetColors>()!
                                  .overspent,
                              minimumSize: const Size.fromHeight(48),
                            ),
                            onPressed: _archive,
                            icon: const Icon(Icons.money_off_rounded),
                            label: Text(l10n.stopIncome),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    textStyle: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  onPressed: _save,
                  child: FittedLabel(_editing ? l10n.save : l10n.create),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
