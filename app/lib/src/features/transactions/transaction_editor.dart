import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../formatting/date_format.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/money.dart';
import '../../widgets/amount_input.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/fitted_label.dart';

/// Opens the quick-add sheet, or the edit sheet when [existing] is given.
Future<void> showTransactionEditor(
  BuildContext context, {
  Transaction? existing,
  String? envelopeId,
}) => showAppSheet<void>(
  context,
  (_) => TransactionEditor(existing: existing, initialEnvelopeId: envelopeId),
);

/// Amount, envelope, optional description, date, expense or refund.
///
/// No envelope is preselected for a new transaction: every transaction is
/// attached to an envelope on purpose (Misc included).
class TransactionEditor extends ConsumerStatefulWidget {
  const TransactionEditor({this.existing, this.initialEnvelopeId, super.key});

  final Transaction? existing;
  final String? initialEnvelopeId;

  @override
  ConsumerState<TransactionEditor> createState() => _TransactionEditorState();
}

class _TransactionEditorState extends ConsumerState<TransactionEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController();
  late final _description = TextEditingController(
    text: widget.existing?.description,
  );
  late String? _envelopeId =
      widget.existing?.envelopeId ?? widget.initialEnvelopeId;
  late TransactionKind _kind = widget.existing?.kind ?? TransactionKind.expense;
  late CalendarDate _date = widget.existing?.date ?? ref.read(todayProvider);
  bool _envelopeMissing = false;
  bool _saving = false;

  bool get _editing => widget.existing != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_amount.text.isEmpty && widget.existing != null) {
      _amount.text = amountInputText(context, widget.existing!.amount);
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_date.year, _date.month, _date.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _date = CalendarDate.fromDateTime(picked));
    }
  }

  Future<void> _save(BudgetSnapshot snapshot) async {
    final formValid = _formKey.currentState!.validate();
    setState(() => _envelopeMissing = _envelopeId == null);
    if (!formValid || _envelopeId == null) return;
    final amount = Money.tryParse(_amount.text, snapshot.currency)!;
    final repository = ref.read(repositoryProvider);
    setState(() => _saving = true);
    try {
      if (_editing) {
        await repository.updateTransaction(
          Transaction(
            id: widget.existing!.id,
            date: _date,
            amount: amount,
            envelopeId: _envelopeId!,
            kind: _kind,
            description: _description.text,
            recurringRuleId: widget.existing!.recurringRuleId,
          ),
        );
      } else {
        await repository.addTransaction(
          date: _date,
          amount: amount,
          envelopeId: _envelopeId!,
          kind: _kind,
          description: _description.text,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    if (snapshot == null) return const SizedBox.shrink();
    final today = ref.watch(todayProvider);
    final period = snapshot.periodOf(_date);
    final envelopes =
        snapshot.data.envelopes
            .where((e) => e.isVisibleIn(period) || e.id == _envelopeId)
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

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
                _editing ? l10n.editTransaction : l10n.addTransaction,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              SegmentedButton<TransactionKind>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: TransactionKind.expense,
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                    label: FittedLabel(l10n.expense),
                  ),
                  ButtonSegment(
                    value: TransactionKind.refund,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                    label: FittedLabel(l10n.refund),
                  ),
                ],
                selected: {_kind},
                onSelectionChanged: (s) => setState(() => _kind = s.single),
              ),
              const SizedBox(height: 16),
              AmountInput(
                controller: _amount,
                currency: snapshot.currency,
                semanticsLabel: l10n.amount,
                autofocus: !_editing,
                validator: (text) {
                  final value = Money.tryParse(text ?? '', snapshot.currency);
                  if (value == null || !value.isPositive) {
                    return l10n.amountInvalid;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Text(l10n.envelope, style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final envelope in envelopes)
                    ChoiceChip(
                      // The envelope's icon stays visible when selected.
                      showCheckmark: false,
                      avatar: Icon(
                        envelopeIcon(envelope.icon),
                        color: envelopeColor(context, envelope.color),
                      ),
                      label: Text(envelope.name),
                      selected: _envelopeId == envelope.id,
                      onSelected: (_) => setState(() {
                        _envelopeId = envelope.id;
                        _envelopeMissing = false;
                      }),
                    ),
                ],
              ),
              if (_envelopeMissing)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    l10n.envelopeRequired,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _description,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.descriptionOptional,
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: ActionChip(
                  avatar: const Icon(Icons.event_rounded),
                  label: Text(
                    _date == today
                        ? l10n.today
                        : formatLongDate(context, _date),
                  ),
                  onPressed: _pickDate,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : () => _save(snapshot),
                child: Text(_editing ? l10n.save : l10n.add),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
