import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../formatting/date_format.dart';
import '../../theme/tokens.dart';
import '../../widgets/amount_keypad.dart';
import '../../widgets/envelope_status.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/eyebrow.dart';
import '../../widgets/fitted_label.dart';
import '../../widgets/money.dart';
import '../../widgets/pill.dart';
import '../../widgets/round_icon_button.dart';

/// Opens the add-expense screen, or the same screen to edit [existing]
/// (spec 0004, R13, R20), above the navigation. With [envelopeId], that
/// envelope is chosen already.
Future<void> showTransactionEditor(
  BuildContext context, {
  Transaction? existing,
  String? envelopeId,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) =>
        TransactionEditor(existing: existing, initialEnvelopeId: envelopeId),
  ),
);

/// Amount on a keypad, envelope, date, optional note, expense or refund
/// (spec 0004, R13 to R20).
///
/// No envelope is chosen for a new transaction: every transaction is
/// attached to an envelope on purpose (Misc included).
class TransactionEditor extends ConsumerStatefulWidget {
  const TransactionEditor({this.existing, this.initialEnvelopeId, super.key});

  final Transaction? existing;
  final String? initialEnvelopeId;

  @override
  ConsumerState<TransactionEditor> createState() => _TransactionEditorState();
}

class _TransactionEditorState extends ConsumerState<TransactionEditor> {
  late String _typed = widget.existing == null
      ? ''
      : keypadText(widget.existing!.amount);
  late final _note = TextEditingController(text: widget.existing?.description);
  final _noteFocus = FocusNode();
  late String? _envelopeId =
      widget.existing?.envelopeId ?? widget.initialEnvelopeId;
  late TransactionKind _kind = widget.existing?.kind ?? TransactionKind.expense;
  late CalendarDate _date = widget.existing?.date ?? ref.read(todayProvider);
  bool _envelopeMissing = false;
  bool _saving = false;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    // The system keyboard, for the note, hides the keypad (R18).
    _noteFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _note.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  void _press(KeypadKey key) {
    final typed = keypadInput(_typed, key);
    if (typed != _typed) setState(() => _typed = typed);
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
    setState(() => _envelopeMissing = _envelopeId == null);
    final amount = keypadAmount(_typed, snapshot.currency);
    if (_envelopeId == null || !amount.isPositive) return;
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
            description: _note.text,
            recurringRuleId: widget.existing!.recurringRuleId,
          ),
        );
      } else {
        await repository.addTransaction(
          date: _date,
          amount: amount,
          envelopeId: _envelopeId!,
          kind: _kind,
          description: _note.text,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Deletes the transaction being edited, with "Undo" (R20).
  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(repositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final id = widget.existing!.id;
    await repository.deleteTransaction(id);
    navigator.pop();
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.transactionDeleted),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => repository.restoreTransaction(id),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    if (snapshot == null) return const Scaffold();
    final today = ref.watch(todayProvider);
    final period = snapshot.periodOf(_date);
    final summary = BudgetEngine.summarize(snapshot.data, period, today: today);
    final summaries = {for (final s in summary.envelopes) s.envelope.id: s};
    final envelopes =
        snapshot.data.envelopes
            .where((e) => e.isVisibleIn(period) || e.id == _envelopeId)
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final amount = keypadAmount(_typed, snapshot.currency);
    final keypad = !_noteFocus.hasFocus;

    return Focus(
      autofocus: true,
      // A hardware keyboard types the amount too, except in the note.
      onKeyEvent: (node, event) {
        if (_noteFocus.hasFocus) return KeyEventResult.ignored;
        final key = keypadKeyOf(event);
        if (key == null) return KeyEventResult.ignored;
        _press(key);
        return KeyEventResult.handled;
      },
      child: Scaffold(
        body: SafeArea(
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
                _Header(
                  title: _editing ? l10n.editTransaction : l10n.addTransaction,
                  onDelete: _editing ? _delete : null,
                ),
                const SizedBox(height: Space.l),
                SegmentedButton<TransactionKind>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: TransactionKind.expense,
                      label: FittedLabel(l10n.expense),
                    ),
                    ButtonSegment(
                      value: TransactionKind.refund,
                      label: FittedLabel(l10n.refund),
                    ),
                  ],
                  selected: {_kind},
                  onSelectionChanged: (s) => setState(() => _kind = s.single),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(top: Space.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TypedAmount(typed: _typed, currency: snapshot.currency),
                        const SizedBox(height: Space.s),
                        Center(
                          child: _Effect(
                            envelope: summaries[_envelopeId],
                            spending: _spending(amount, snapshot),
                          ),
                        ),
                        const SizedBox(height: Space.xl),
                        Eyebrow(l10n.envelope),
                        const SizedBox(height: Space.m - 2),
                        _EnvelopePicker(
                          envelopes: envelopes,
                          summaries: summaries,
                          selected: _envelopeId,
                          onSelected: (id) => setState(() {
                            _envelopeId = id;
                            _envelopeMissing = false;
                          }),
                        ),
                        if (_envelopeMissing)
                          Padding(
                            padding: const EdgeInsets.only(top: Space.s),
                            child: Text(
                              l10n.envelopeRequired,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.error,
                              ),
                            ),
                          ),
                        const SizedBox(height: Space.l),
                        _DatePills(
                          date: _date,
                          today: today,
                          onToday: () => setState(() => _date = today),
                          onYesterday: () =>
                              setState(() => _date = today.addDays(-1)),
                          onOther: _pickDate,
                        ),
                        const SizedBox(height: Space.m),
                        TextField(
                          controller: _note,
                          focusNode: _noteFocus,
                          textCapitalization: TextCapitalization.sentences,
                          onTapOutside: (_) => _noteFocus.unfocus(),
                          decoration: InputDecoration(
                            hintText: l10n.noteHint,
                            prefixIcon: const Icon(Icons.edit_note_rounded),
                            border: const OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(Radii.row),
                              ),
                              borderSide: BorderSide.none,
                            ),
                            fillColor: theme.colorScheme.surfaceContainerLow,
                          ),
                        ),
                        const SizedBox(height: Space.m),
                      ],
                    ),
                  ),
                ),
                if (keypad) ...[
                  AmountKeypad(onKey: _press),
                  const SizedBox(height: Space.s),
                ],
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    textStyle: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  onPressed: _saving || !amount.isPositive
                      ? null
                      : () => _save(snapshot),
                  child: FittedLabel(
                    _editing
                        ? l10n.save
                        : l10n.addAmount(money(context, amount)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// What the expense typed adds to the envelope's spending. When editing,
  /// the transaction is already counted in its envelope: only the
  /// difference is added.
  Money _spending(Money amount, BudgetSnapshot snapshot) {
    final typed = _kind == TransactionKind.expense ? amount : -amount;
    final existing = widget.existing;
    if (existing == null ||
        existing.envelopeId != _envelopeId ||
        snapshot.periodOf(existing.date) != snapshot.periodOf(_date)) {
      return typed;
    }
    return typed - existing.spending;
  }
}

/// Close, the title, and delete when editing (R13, R20).
class _Header extends StatelessWidget {
  const _Header({required this.title, this.onDelete});

  final String title;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    return Row(
      children: [
        RoundIconButton(
          icon: Icons.close_rounded,
          tooltip: material.closeButtonTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        ),
        if (onDelete != null)
          RoundIconButton(
            icon: Icons.delete_outline_rounded,
            tooltip: l10n.delete,
            onPressed: onDelete,
          )
        else
          // Keeps the title in the middle.
          const SizedBox(width: 48),
      ],
    );
  }
}

/// What will be left in the chosen envelope after the expense, in the
/// colour of its status then (R15). Nothing before an envelope is chosen.
class _Effect extends StatelessWidget {
  const _Effect({required this.envelope, required this.spending});

  final EnvelopeSummary? envelope;
  final Money spending;

  @override
  Widget build(BuildContext context) {
    final current = envelope;
    if (current == null) return const SizedBox(height: 28);
    final l10n = AppLocalizations.of(context);
    final after = current.withSpending(spending);
    final left = after.available;
    final name = current.envelope.name;
    return Semantics(
      liveRegion: true,
      child: Pill(
        label: left.isNegative
            ? l10n.addExpenseOverAfter(name, money(context, -left))
            : l10n.addExpenseLeftAfter(money(context, left), name),
        color: statusColor(context, after.status),
        background: Color.alphaBlend(
          statusColor(context, after.status).withValues(
            alpha: Theme.of(context).brightness == Brightness.dark
                ? 0.18
                : 0.12,
          ),
          Theme.of(context).colorScheme.surfaceContainerLow,
        ),
      ),
    );
  }
}

/// The envelopes as tiles in a row that scrolls sideways (R16): icon, name,
/// what is left. The chosen one has an accent outline, and is scrolled into
/// view when the screen opens.
class _EnvelopePicker extends StatefulWidget {
  const _EnvelopePicker({
    required this.envelopes,
    required this.summaries,
    required this.selected,
    required this.onSelected,
  });

  final List<Envelope> envelopes;
  final Map<String, EnvelopeSummary> summaries;
  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  State<_EnvelopePicker> createState() => _EnvelopePickerState();
}

class _EnvelopePickerState extends State<_EnvelopePicker> {
  final _selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.selected != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final selected = _selectedKey.currentContext;
        if (selected != null && selected.mounted) {
          Scrollable.ensureVisible(selected, alignment: 0.5);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final envelope in widget.envelopes)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: Space.s + 2),
                child: _tile(context, envelope, l10n, theme, muted),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    Envelope envelope,
    AppLocalizations l10n,
    ThemeData theme,
    Color muted,
  ) {
    final selected = envelope.id == widget.selected;
    final summary = widget.summaries[envelope.id];
    final available = summary?.available;
    final String? left = available == null
        ? null
        : available.isNegative
        ? statusLabel(context, EnvelopeStatus.overspent)
        : l10n.leftAmount(money(context, available));
    return Semantics(
      key: selected ? _selectedKey : null,
      button: true,
      selected: selected,
      label: [envelope.name, ?left].join(', '),
      excludeSemantics: true,
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: selected ? theme.colorScheme.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          onTap: () => widget.onSelected(envelope.id),
          child: Container(
            width: 112,
            padding: const EdgeInsets.all(Space.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EnvelopeAvatar.of(envelope, size: 32, square: true),
                const SizedBox(height: Space.s + 2),
                Text(
                  envelope.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (left != null)
                  Text(
                    left,
                    maxLines: 2,
                    style: theme.textTheme.labelSmall?.copyWith(color: muted),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Today, Yesterday, Other date (R17). Another date shows itself on the
/// third pill.
class _DatePills extends StatelessWidget {
  const _DatePills({
    required this.date,
    required this.today,
    required this.onToday,
    required this.onYesterday,
    required this.onOther,
  });

  final CalendarDate date;
  final CalendarDate today;
  final VoidCallback onToday;
  final VoidCallback onYesterday;
  final VoidCallback onOther;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final yesterday = today.addDays(-1);
    final other = date != today && date != yesterday;
    return Wrap(
      spacing: Space.s,
      runSpacing: Space.s,
      children: [
        ChoiceChip(
          label: Text(l10n.today),
          selected: date == today,
          onSelected: (_) => onToday(),
        ),
        ChoiceChip(
          label: Text(l10n.dateYesterday),
          selected: date == yesterday,
          onSelected: (_) => onYesterday(),
        ),
        ChoiceChip(
          avatar: Icon(
            Icons.calendar_month_rounded,
            color: other ? Theme.of(context).colorScheme.surface : null,
          ),
          label: Text(other ? formatShortDate(context, date) : l10n.dateOther),
          selected: other,
          onSelected: (_) => onOther(),
        ),
      ],
    );
  }
}
