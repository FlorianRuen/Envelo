import 'package:envelo_core/envelo_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../formatting/date_format.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/editor_header.dart';
import '../../widgets/envelope_picker.dart';
import '../../widgets/eyebrow.dart';
import '../../widgets/fitted_label.dart';
import '../../widgets/large_amount_field.dart';
import '../../widgets/money.dart';
import '../../widgets/pill.dart';
import '../../widgets/pill_strip.dart';
import '../../widgets/row_card.dart';

/// What [RecurringEditor] returns.
class RecurringFormResult {
  const RecurringFormResult({
    required this.name,
    required this.envelopeKey,
    required this.frequency,
    required this.dayOfMonth,
    required this.monthOfYear,
    required this.pricingMode,
    required this.prices,
    required this.startDate,
    required this.endDate,
    this.kind = RecurringKind.directDebit,
    this.commitmentEnd,
    this.renewalMonths,
  });

  final String name;
  final String envelopeKey;
  final RecurrenceFrequency frequency;
  final int dayOfMonth;
  final int? monthOfYear;
  final PricingMode pricingMode;
  final List<Effective<Money>> prices;
  final CalendarDate startDate;
  final CalendarDate? endDate;

  /// Direct debit, subscription or instalments (spec 0018, R1); the
  /// commitment is null when it is not a subscription (R6).
  final RecurringKind kind;
  final CalendarDate? commitmentEnd;
  final int? renewalMonths;
}

/// Opens the recurring payment editor full height, above the navigation
/// (spec 0008, R25). Returns `null` when closed without saving, or after
/// [onDelete].
Future<RecurringFormResult?> showRecurringEditor(
  BuildContext context, {
  required Currency currency,
  required List<Envelope> envelopes,
  required Map<String, EnvelopeSummary> summaries,
  required CalendarDate periodStart,
  required CalendarDate today,
  RecurringRule? existing,
  Future<void> Function()? onDelete,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => RecurringEditor(
      currency: currency,
      envelopes: envelopes,
      summaries: summaries,
      periodStart: periodStart,
      today: today,
      existing: existing,
      onDelete: onDelete,
    ),
  ),
);

/// KIND, a capsule Direct debit · Subscription · Instalments with a line
/// saying what it is for (spec 0018, R2, R6), then the form of the kind:
///
/// - a direct debit: name, price (fixed or month by month), envelope,
///   frequency, due day, first payment and optional end (spec 0008, R25 to
///   R28; spec 0018, R3);
/// - a subscription: the same with its contract (spec 0011, R1; spec 0018,
///   R4);
/// - instalments: name, total, number of payments, first payment, the
///   summary line and the envelope (spec 0018, R11 to R14, R21).
///
/// "Delete" when editing.
class RecurringEditor extends StatefulWidget {
  const RecurringEditor({
    required this.currency,
    required this.envelopes,
    required this.summaries,
    required this.periodStart,
    required this.today,
    this.existing,
    this.onDelete,
    super.key,
  });

  final Currency currency;

  /// The envelopes offered, in their order. An archived envelope the
  /// payment still goes to comes last.
  final List<Envelope> envelopes;

  /// What is left in each envelope this period, for the tiles.
  final Map<String, EnvelopeSummary> summaries;

  /// Start of the current period: the default first payment is the first
  /// due date from there, so a payment already made this period counts.
  final CalendarDate periodStart;

  /// The first payment of a new instalment plan (spec 0018, R11), and the
  /// day that tells whether a payment was taken (R6, R21).
  final CalendarDate today;
  final RecurringRule? existing;

  /// Deletes [existing], once confirmed (R28).
  final Future<void> Function()? onDelete;

  @override
  State<RecurringEditor> createState() => _RecurringEditorState();
}

class _MonthPrice {
  _MonthPrice(this.month, String text)
    : amount = TextEditingController(text: text);

  CalendarDate month;
  final TextEditingController amount;
}

class _RecurringEditorState extends State<RecurringEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  final _amount = TextEditingController();
  late String? _envelopeKey = widget.existing?.envelopeId;
  late RecurrenceFrequency _frequency =
      widget.existing?.frequency ?? RecurrenceFrequency.monthly;
  late int _day = widget.existing?.dayOfMonth ?? 1;
  late int _month = widget.existing?.monthOfYear ?? widget.periodStart.month;
  late PricingMode _mode = widget.existing?.pricingMode ?? PricingMode.fixed;
  late CalendarDate? _startDate = widget.existing?.startDate;
  late CalendarDate? _endDate = widget.existing?.endDate;
  late RecurringKind _kind = widget.existing?.kind ?? RecurringKind.directDebit;
  late CalendarDate? _commitmentEnd = widget.existing?.commitmentEnd;
  late bool _renews = widget.existing?.renewalMonths != null;
  late int _renewalMonths = widget.existing?.renewalMonths ?? 12;

  /// "Stop the payments at the end": on when the last payment is the
  /// commitment date of a commitment that does not renew.
  late bool _stopAtEnd =
      !_renews && _commitmentEnd != null && _endDate == _commitmentEnd;
  final List<_MonthPrice> _monthPrices = [];

  // Instalments (spec 0018, R11).
  final _total = TextEditingController();
  final _otherCount = TextEditingController();
  int? _count;
  bool _otherSelected = false;
  late CalendarDate _firstPayment = widget.today;
  bool _countMissing = false;
  CalendarDate? _priceChangeFrom;
  bool _initialized = false;
  bool _envelopeMissing = false;

  bool get _editing => widget.existing != null;

  bool get _instalments => _kind == RecurringKind.instalments;

  /// A payment of the payment being edited may have been taken: it can no
  /// longer change to or from instalments (R6), and a plan keeps its first
  /// payment date (R21).
  bool get _started => widget.existing?.hasStarted(widget.today) ?? false;

  /// The payments of the plan being edited already taken (R21).
  int get _taken => widget.existing?.isInstalments ?? false
      ? InstalmentPlan.of(widget.existing!)!.takenOn(widget.today)
      : 0;

  /// The number of payments chosen: a pill, or the Other field.
  int? get _chosenCount =>
      _otherSelected ? int.tryParse(_otherCount.text.trim()) : _count;

  Money? get _currentFixedPrice {
    final rule = widget.existing;
    if (rule == null) return null;
    return rule.prices.valueAt(_nextDue ?? widget.periodStart) ??
        rule.prices.changes.last.value;
  }

  CalendarDate? get _nextDue =>
      _ruleWith(Money(1, widget.currency), start: widget.periodStart)
          ?.dueDatesBetween(
            widget.periodStart,
            widget.periodStart.addMonths(13),
          )
          .firstOrNull;

  RecurringRule? _ruleWith(Money price, {required CalendarDate start}) {
    try {
      return RecurringRule(
        id: 'preview',
        name: 'preview',
        envelopeId: 'preview',
        frequency: _frequency,
        dayOfMonth: _day,
        monthOfYear: _frequency == RecurrenceFrequency.yearly ? _month : null,
        startDate: start,
        prices: [Effective(start, price)],
      );
    } on ArgumentError {
      return null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final rule = widget.existing;
    if (rule == null) return;
    if (InstalmentPlan.of(rule) case final plan?) {
      _total.text = amountInputText(context, plan.total);
      _firstPayment = plan.firstPayment;
      if (InstalmentPlan.countPills.contains(plan.count)) {
        _count = plan.count;
      } else {
        _otherSelected = true;
        _otherCount.text = '${plan.count}';
      }
      // The direct debit form starts empty, as for a new payment (R6).
      _endDate = null;
      _startDate = null;
      return;
    }
    if (rule.pricingMode == PricingMode.fixed) {
      _amount.text = amountInputText(context, _currentFixedPrice);
    } else {
      for (final change in rule.prices.changes) {
        _monthPrices.add(
          _MonthPrice(change.from, amountInputText(context, change.value)),
        );
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _total.dispose();
    _otherCount.dispose();
    for (final price in _monthPrices) {
      price.amount.dispose();
    }
    super.dispose();
  }

  Future<CalendarDate?> _pickDate(CalendarDate initial) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(initial.year, initial.month, initial.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    return picked == null ? null : CalendarDate.fromDateTime(picked);
  }

  void _addMonth() {
    final last = _monthPrices.isEmpty
        ? CalendarDate(widget.periodStart.year, widget.periodStart.month, 1)
        : _monthPrices.last.month.addMonths(1);
    setState(() => _monthPrices.add(_MonthPrice(last, '')));
  }

  /// Changes the kind (R6): between direct debit and subscription every
  /// field is kept; to or from instalments, the name and the envelope are
  /// kept and the other fields start empty, as for a new payment.
  void _setKind(RecurringKind kind) => setState(() {
    final across = (kind == RecurringKind.instalments) != _instalments;
    _kind = kind;
    if (!across) return;
    if (_instalments) {
      _total.clear();
      _otherCount.clear();
      _count = null;
      _otherSelected = false;
      _firstPayment = widget.today;
      _countMissing = false;
    } else {
      _amount.clear();
      for (final price in _monthPrices) {
        price.amount.dispose();
      }
      _monthPrices.clear();
      _mode = PricingMode.fixed;
      _frequency = RecurrenceFrequency.monthly;
      _day = 1;
      _month = widget.periodStart.month;
      _startDate = null;
      _endDate = null;
      _commitmentEnd = null;
      _renews = false;
      _renewalMonths = 12;
      _stopAtEnd = false;
      _priceChangeFrom = null;
    }
  });

  /// The plan of the total and number entered, from its first payment; null
  /// while they cannot be saved.
  InstalmentPlan? get _plan {
    final total = Money.tryParse(_total.text, widget.currency);
    final count = _chosenCount;
    if (total == null ||
        InstalmentPlan.check(total: total, count: count, taken: _taken) !=
            null) {
      return null;
    }
    return InstalmentPlan.split(
      total: total,
      count: count!,
      firstPayment: _started ? widget.existing!.startDate : _firstPayment,
    );
  }

  String? _validateTotal(String? text) {
    final l10n = AppLocalizations.of(context);
    final total = Money.tryParse(text ?? '', widget.currency);
    if (total == null || !total.isPositive) return l10n.amountInvalid;
    final count = _chosenCount;
    if (InstalmentPlan.check(total: total, count: count) ==
        InstalmentPlanError.totalTooSmall) {
      return l10n.instalmentsTotalTooSmall(count!);
    }
    return null;
  }

  String? _validateOtherCount(String? text) {
    final l10n = AppLocalizations.of(context);
    final count = int.tryParse((text ?? '').trim());
    if (count == null) return l10n.instalmentsCountRequired;
    if (count < InstalmentPlan.minCount || count > InstalmentPlan.maxCount) {
      return l10n.instalmentsCountRange;
    }
    if (count < _taken) return l10n.instalmentsCountTaken(_taken);
    return null;
  }

  void _submitInstalments() {
    setState(() {
      _envelopeMissing = _envelopeKey == null;
      _countMissing = !_otherSelected && _count == null;
    });
    final valid = _formKey.currentState!.validate();
    if (!valid || _countMissing || _envelopeKey == null) return;
    final plan = _plan;
    if (plan == null) return;
    Navigator.of(context).pop(
      RecurringFormResult(
        name: _name.text.trim(),
        envelopeKey: _envelopeKey!,
        kind: RecurringKind.instalments,
        frequency: RecurrenceFrequency.monthly,
        dayOfMonth: plan.dayOfMonth,
        monthOfYear: null,
        pricingMode: PricingMode.fixed,
        prices: plan.prices,
        startDate: plan.firstPayment,
        endDate: plan.lastPayment,
      ),
    );
  }

  void _submit() {
    if (_instalments) return _submitInstalments();
    final l10n = AppLocalizations.of(context);
    setState(() => _envelopeMissing = _envelopeKey == null);
    if (!_formKey.currentState!.validate()) return;
    if (_envelopeKey == null) return;
    final firstDue = _nextDue ?? widget.periodStart;
    final start = _startDate ?? firstDue;

    final List<Effective<Money>> prices;
    if (_mode == PricingMode.fixed) {
      final amount = Money.tryParse(_amount.text, widget.currency)!;
      final rule = widget.existing;
      if (rule == null || rule.pricingMode != PricingMode.fixed) {
        prices = [Effective(start, amount)];
      } else if (amount == _currentFixedPrice) {
        prices = rule.prices.changes;
      } else {
        prices = [
          ...rule.prices.changes,
          Effective(_priceChangeFrom ?? firstDue, amount),
        ];
      }
    } else {
      if (_monthPrices.isEmpty) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(l10n.perMonthPricesRequired)));
        return;
      }
      prices = [
        for (final price in _monthPrices)
          Effective(
            price.month,
            Money.tryParse(price.amount.text, widget.currency)!,
          ),
      ];
    }

    Navigator.of(context).pop(
      RecurringFormResult(
        name: _name.text.trim(),
        envelopeKey: _envelopeKey!,
        frequency: _frequency,
        dayOfMonth: _day,
        monthOfYear: _frequency == RecurrenceFrequency.yearly ? _month : null,
        pricingMode: _mode,
        prices: prices,
        startDate: start,
        endDate: _endDate,
        // Not used, and so cleared, when it is not a subscription (spec
        // 0018, R6).
        kind: _kind,
        commitmentEnd: _isSubscription ? _commitmentEnd : null,
        renewalMonths: _isSubscription && _commitmentEnd != null && _renews
            ? _renewalMonths
            : null,
      ),
    );
  }

  bool get _isSubscription => _kind == RecurringKind.subscription;

  /// Sets the commitment date, or clears it with [date] null. The last
  /// payment follows it while "Stop the payments at the end" is on.
  void _setCommitmentEnd(CalendarDate? date) => setState(() {
    _commitmentEnd = date;
    if (!_stopAtEnd) return;
    if (date == null) {
      _stopAtEnd = false;
      _endDate = null;
    } else {
      _endDate = date;
    }
  });

  /// "Renews automatically": a commitment that renews has no last payment
  /// at its end, so "Stop the payments at the end" is turned off.
  void _setRenews(bool renews) => setState(() {
    _renews = renews;
    if (renews && _stopAtEnd) {
      _stopAtEnd = false;
      _endDate = null;
    }
  });

  /// "Stop the payments at the end" sets the last payment to the
  /// commitment date; turning it off clears it (R1).
  void _setStopAtEnd(bool stop) => setState(() {
    _stopAtEnd = stop;
    _endDate = stop ? _commitmentEnd : null;
  });

  /// The END DATE row stays editable: a last payment other than the
  /// commitment date turns "Stop the payments at the end" off.
  void _setEndDate(CalendarDate? date) => setState(() {
    _endDate = date;
    if (date != _commitmentEnd) _stopAtEnd = false;
  });

  /// Deletes the payment, after the confirmation of today (R28).
  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteRecurringTitle(widget.existing!.name)),
        content: Text(l10n.deleteRecurringBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await widget.onDelete!();
    if (mounted) Navigator.of(context).pop();
  }

  String? _validateAmount(String? text) {
    final value = Money.tryParse(text ?? '', widget.currency);
    return value == null || !value.isPositive
        ? AppLocalizations.of(context).amountInvalid
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final fixedPrice = _currentFixedPrice;
    final enteredPrice = Money.tryParse(_amount.text, widget.currency);
    final priceChanged =
        _editing &&
        widget.existing!.pricingMode == PricingMode.fixed &&
        _mode == PricingMode.fixed &&
        enteredPrice != null &&
        enteredPrice != fixedPrice;
    final firstDue = _nextDue;

    Widget group(String title) => Padding(
      padding: const EdgeInsets.only(top: Space.xl, bottom: Space.m - 2),
      child: Eyebrow(title),
    );

    Widget dateRow({
      required IconData icon,
      required String title,
      required String value,
      required VoidCallback? onTap,
      Widget? trailing,
    }) => RowCard(
      child: ListTile(
        leading: IconDisc(icon),
        title: Text(title),
        subtitle: Text(value),
        trailing:
            trailing ??
            (onTap == null ? null : const Icon(Icons.chevron_right_rounded)),
        onTap: onTap,
      ),
    );

    // R2, R6: the kind, what it is for, and why it cannot change.
    bool kindEnabled(RecurringKind kind) =>
        widget.existing?.canChangeKind(kind, widget.today) ?? true;
    final kindLocked =
        _editing && RecurringKind.values.any((kind) => !kindEnabled(kind));
    final kindSection = <Widget>[
      Padding(
        padding: const EdgeInsets.only(bottom: Space.m - 2),
        child: Eyebrow(l10n.recurringKindEyebrow),
      ),
      SegmentedButton<RecurringKind>(
        showSelectedIcon: false,
        segments: [
          for (final (kind, label) in [
            (RecurringKind.directDebit, l10n.recurringKindDirectDebit),
            (RecurringKind.subscription, l10n.recurringKindSubscription),
            (RecurringKind.instalments, l10n.recurringKindInstalments),
          ])
            ButtonSegment(
              value: kind,
              label: FittedLabel(label),
              enabled: kindEnabled(kind),
            ),
        ],
        selected: {_kind},
        onSelectionChanged: (s) => _setKind(s.single),
      ),
      const SizedBox(height: Space.s),
      Text(switch (_kind) {
        RecurringKind.directDebit => l10n.recurringKindDirectDebitHint,
        RecurringKind.subscription => l10n.recurringKindSubscriptionHint,
        RecurringKind.instalments => l10n.recurringKindInstalmentsHint,
      }, style: muted),
      if (kindLocked) ...[
        const SizedBox(height: Space.xs),
        Text(l10n.recurringKindLocked, style: muted),
      ],
      const SizedBox(height: Space.l),
    ];

    final envelopeSection = <Widget>[
      group(l10n.envelopeEyebrow),
      EnvelopePicker(
        envelopes: widget.envelopes,
        summaries: widget.summaries,
        selected: _envelopeKey,
        onSelected: (key) => setState(() {
          _envelopeKey = key;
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
    ];

    List<Widget> instalmentsSection() {
      final taken = _taken;
      final plan = _plan;
      final first = _started ? widget.existing!.startDate : _firstPayment;
      final error = theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.error,
      );
      Widget countPill(String label, {required bool selected, int? count}) =>
          ChoiceChip(
            showCheckmark: false,
            label: Text(label),
            selected: selected,
            // Fewer payments than those taken cannot be chosen (R21).
            onSelected: count != null && count < taken
                ? null
                : (_) => setState(() {
                    _otherSelected = count == null;
                    _count = count;
                    _countMissing = false;
                  }),
          );
      return [
        group(l10n.instalmentsTotal),
        LargeAmountField(
          controller: _total,
          currency: widget.currency,
          label: l10n.instalmentsTotal,
          validator: _validateTotal,
          onChanged: (_) => setState(() {}),
        ),
        group(l10n.instalmentsCountEyebrow),
        Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            for (final count in InstalmentPlan.countPills)
              countPill(
                '$count',
                count: count,
                selected: !_otherSelected && _count == count,
              ),
            countPill(l10n.instalmentsOther, selected: _otherSelected),
          ],
        ),
        if (_countMissing)
          Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: Text(l10n.instalmentsCountRequired, style: error),
          ),
        if (_otherSelected)
          Padding(
            padding: const EdgeInsets.only(top: Space.m),
            child: TextFormField(
              controller: _otherCount,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: l10n.instalmentsCountEyebrow,
              ),
              validator: _validateOtherCount,
              onChanged: (_) => setState(() {}),
            ),
          ),
        if (taken > 0)
          Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: Text(l10n.instalmentsTaken(taken), style: muted),
          ),
        const SizedBox(height: Space.xl),
        // The first payment of a started plan cannot change (R21).
        dateRow(
          icon: Icons.event_available_rounded,
          title: l10n.instalmentsFirst,
          value: formatDateWithYear(context, first),
          onTap: _started
              ? null
              : () async {
                  final date = await _pickDate(_firstPayment);
                  if (date != null) setState(() => _firstPayment = date);
                },
        ),
        if (plan != null)
          Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: Text(
              plan.isEven
                  ? l10n.instalmentsSummaryEven(
                      plan.count,
                      money(context, plan.firstAmount),
                      formatDateWithYear(context, plan.lastPayment),
                    )
                  : l10n.instalmentsSummaryUneven(
                      money(context, plan.firstAmount),
                      plan.count - 1,
                      money(context, plan.otherAmount),
                      formatDateWithYear(context, plan.lastPayment),
                    ),
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ...envelopeSection,
      ];
    }

    Widget switchRow({
      required IconData icon,
      required String title,
      required bool value,
      required ValueChanged<bool> onChanged,
    }) => RowCard(
      child: SwitchListTile(
        secondary: IconDisc(icon),
        title: Text(title),
        value: value,
        onChanged: onChanged,
      ),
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
                  title: _editing ? l10n.editRecurring : l10n.newRecurring,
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
                        ...kindSection,
                        TextFormField(
                          controller: _name,
                          autofocus: !_editing,
                          textCapitalization: TextCapitalization.sentences,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          decoration: InputDecoration(
                            labelText: l10n.name,
                            hintText: _instalments
                                ? l10n.instalmentsNameHint
                                : l10n.recurringNameHint,
                          ),
                          validator: (text) => (text ?? '').trim().isEmpty
                              ? l10n.nameRequired
                              : null,
                        ),
                        if (_instalments)
                          ...instalmentsSection()
                        else ...[
                          group(l10n.priceEyebrow),
                          SegmentedButton<PricingMode>(
                            showSelectedIcon: false,
                            segments: [
                              ButtonSegment(
                                value: PricingMode.fixed,
                                label: FittedLabel(l10n.priceFixed),
                              ),
                              ButtonSegment(
                                value: PricingMode.perMonth,
                                label: FittedLabel(l10n.pricePerMonth),
                              ),
                            ],
                            selected: {_mode},
                            onSelectionChanged: (s) => setState(() {
                              _mode = s.single;
                              if (_mode == PricingMode.perMonth &&
                                  _monthPrices.isEmpty) {
                                _addMonth();
                              }
                            }),
                          ),
                          const SizedBox(height: Space.m),
                          if (_mode == PricingMode.fixed) ...[
                            LargeAmountField(
                              controller: _amount,
                              currency: widget.currency,
                              label: l10n.amount,
                              validator: _validateAmount,
                              onChanged: (_) => setState(() {}),
                            ),
                            if (priceChanged) ...[
                              const SizedBox(height: Space.s),
                              dateRow(
                                icon: Icons.trending_up_rounded,
                                title: l10n.newPriceFrom,
                                value: formatDateWithYear(
                                  context,
                                  _priceChangeFrom ??
                                      firstDue ??
                                      widget.periodStart,
                                ),
                                onTap: () async {
                                  final date = await _pickDate(
                                    _priceChangeFrom ??
                                        firstDue ??
                                        widget.periodStart,
                                  );
                                  if (date != null) {
                                    setState(() => _priceChangeFrom = date);
                                  }
                                },
                              ),
                            ],
                          ] else ...[
                            Text(l10n.pricePerMonthHint, style: muted),
                            const SizedBox(height: Space.s),
                            for (final (index, price) in _monthPrices.indexed)
                              _MonthPriceRow(
                                price: price,
                                currency: widget.currency,
                                validator: _validateAmount,
                                onPickMonth: () async {
                                  final date = await _pickDate(price.month);
                                  if (date != null) {
                                    setState(
                                      () => price.month = CalendarDate(
                                        date.year,
                                        date.month,
                                        1,
                                      ),
                                    );
                                  }
                                },
                                onRemove: () => setState(() {
                                  _monthPrices.removeAt(index).amount.dispose();
                                }),
                              ),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Pill(
                                label: l10n.addMonth,
                                icon: Icons.add_rounded,
                                onTap: _addMonth,
                              ),
                            ),
                          ],
                          ...envelopeSection,
                          // The contract of a subscription, always shown
                          // (spec 0018, R4).
                          if (_isSubscription) ...[
                            group(l10n.contractEyebrow),
                            dateRow(
                              icon: Icons.handshake_rounded,
                              title: l10n.commitmentUntil,
                              value: _commitmentEnd == null
                                  ? l10n.commitmentNone
                                  : formatDateWithYear(
                                      context,
                                      _commitmentEnd!,
                                    ),
                              trailing: _commitmentEnd == null
                                  ? null
                                  : IconButton(
                                      tooltip: l10n.remove,
                                      icon: const Icon(Icons.close_rounded),
                                      onPressed: () => _setCommitmentEnd(null),
                                    ),
                              onTap: () async {
                                final date = await _pickDate(
                                  _commitmentEnd ??
                                      (firstDue ?? widget.periodStart)
                                          .addMonths(12),
                                );
                                if (date != null) _setCommitmentEnd(date);
                              },
                            ),
                            if (_commitmentEnd != null) ...[
                              switchRow(
                                icon: Icons.autorenew_rounded,
                                title: l10n.renewsAutomatically,
                                value: _renews,
                                onChanged: _setRenews,
                              ),
                              if (_renews)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: Space.s,
                                  ),
                                  child: PillStrip<int>(
                                    values: RecurringRule.renewalTerms,
                                    selected: _renewalMonths,
                                    labelOf: l10n.renewalTerm,
                                    onSelected: (months) =>
                                        setState(() => _renewalMonths = months),
                                  ),
                                )
                              else
                                switchRow(
                                  icon: Icons.event_busy_rounded,
                                  title: l10n.stopAtCommitmentEnd,
                                  value: _stopAtEnd,
                                  onChanged: _setStopAtEnd,
                                ),
                            ],
                          ],
                          const SizedBox(height: Space.xl),
                          SegmentedButton<RecurrenceFrequency>(
                            showSelectedIcon: false,
                            segments: [
                              ButtonSegment(
                                value: RecurrenceFrequency.monthly,
                                label: FittedLabel(l10n.monthly),
                              ),
                              ButtonSegment(
                                value: RecurrenceFrequency.yearly,
                                label: FittedLabel(l10n.yearly),
                              ),
                            ],
                            selected: {_frequency},
                            onSelectionChanged: (s) =>
                                setState(() => _frequency = s.single),
                          ),
                          group(l10n.dueDayEyebrow),
                          PillStrip<int>(
                            values: [for (var day = 1; day <= 31; day++) day],
                            selected: _day,
                            labelOf: (day) => '$day',
                            onSelected: (day) => setState(() => _day = day),
                          ),
                          if (_day > 28)
                            Padding(
                              padding: const EdgeInsets.only(top: Space.s),
                              child: Text(
                                l10n.lastDayFallbackHint,
                                style: muted,
                              ),
                            ),
                          if (_frequency == RecurrenceFrequency.yearly) ...[
                            group(l10n.dueMonth),
                            PillStrip<int>(
                              values: [
                                for (var month = 1; month <= 12; month++) month,
                              ],
                              selected: _month,
                              labelOf: (month) => formatMonth(context, month),
                              onSelected: (month) =>
                                  setState(() => _month = month),
                            ),
                          ],
                          const SizedBox(height: Space.xl),
                          dateRow(
                            icon: Icons.event_available_rounded,
                            title: l10n.firstPayment,
                            value: formatDateWithYear(
                              context,
                              _startDate ?? firstDue ?? widget.periodStart,
                            ),
                            onTap: () async {
                              final date = await _pickDate(
                                _startDate ?? firstDue ?? widget.periodStart,
                              );
                              if (date != null) {
                                setState(() => _startDate = date);
                              }
                            },
                          ),
                          dateRow(
                            icon: Icons.event_busy_rounded,
                            title: l10n.endDate,
                            value: _endDate == null
                                ? l10n.noEndDate
                                : formatDateWithYear(context, _endDate!),
                            trailing: _endDate == null
                                ? null
                                : IconButton(
                                    tooltip: l10n.remove,
                                    icon: const Icon(Icons.close_rounded),
                                    onPressed: () => _setEndDate(null),
                                  ),
                            onTap: () async {
                              final date = await _pickDate(
                                _endDate ?? firstDue ?? widget.periodStart,
                              );
                              if (date != null) _setEndDate(date);
                            },
                          ),
                        ],
                        if (_editing && widget.onDelete != null) ...[
                          const SizedBox(height: Space.l),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: theme
                                  .extension<BudgetColors>()!
                                  .overspent,
                              minimumSize: const Size.fromHeight(48),
                            ),
                            onPressed: _delete,
                            icon: const Icon(Icons.delete_outline_rounded),
                            label: Text(l10n.deleteRecurringButton),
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
                  onPressed: _submit,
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

/// One month of a price month by month (R27): the month, which opens the
/// date picker, its amount, and a remove button.
class _MonthPriceRow extends StatelessWidget {
  const _MonthPriceRow({
    required this.price,
    required this.currency,
    required this.validator,
    required this.onPickMonth,
    required this.onRemove,
  });

  final _MonthPrice price;
  final Currency currency;
  final String? Function(String?) validator;
  final VoidCallback onPickMonth;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return RowCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.xs,
          vertical: Space.xs,
        ),
        child: Row(
          children: [
            Expanded(
              child: TextButton.icon(
                icon: const Icon(Icons.calendar_month_rounded),
                label: Text(
                  '${formatMonth(context, price.month.month)} '
                  '${price.month.year}',
                ),
                onPressed: onPickMonth,
              ),
            ),
            Expanded(
              child: AmountField(
                controller: price.amount,
                currency: currency,
                dense: true,
                validator: validator,
              ),
            ),
            IconButton(
              tooltip: l10n.remove,
              icon: const Icon(Icons.close_rounded),
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}
