import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../formatting/date_format.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/money.dart';
import '../../widgets/fitted_label.dart';

/// An envelope the person can attach a recurring payment to. [key] is the
/// envelope id, or its name during setup when ids do not exist yet.
class EnvelopeOption {
  const EnvelopeOption({
    required this.key,
    required this.name,
    this.icon,
    this.color,
  });

  final String key;
  final String name;
  final String? icon;
  final int? color;
}

/// What [RecurringForm] returns.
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
}

/// Opens the recurring payment form; returns `null` when cancelled.
Future<RecurringFormResult?> showRecurringForm(
  BuildContext context, {
  required Currency currency,
  required List<EnvelopeOption> envelopes,
  required CalendarDate periodStart,
  RecurringRule? existing,
  String? existingEnvelopeKey,
  bool askStartDate = true,
}) => Navigator.of(context).push(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => RecurringForm(
      currency: currency,
      envelopes: envelopes,
      periodStart: periodStart,
      existing: existing,
      existingEnvelopeKey: existingEnvelopeKey,
      askStartDate: askStartDate,
    ),
  ),
);

/// Name, envelope, frequency, due day, price (fixed or month by month),
/// first payment and optional end.
class RecurringForm extends StatefulWidget {
  const RecurringForm({
    required this.currency,
    required this.envelopes,
    required this.periodStart,
    this.existing,
    this.existingEnvelopeKey,
    this.askStartDate = true,
    super.key,
  });

  final Currency currency;
  final List<EnvelopeOption> envelopes;

  /// Start of the current period: the default first payment is the first
  /// due date from there, so a payment already made this period counts.
  final CalendarDate periodStart;
  final RecurringRule? existing;
  final String? existingEnvelopeKey;

  /// During setup the first payment is always the current period start.
  final bool askStartDate;

  @override
  State<RecurringForm> createState() => _RecurringFormState();
}

class _MonthPrice {
  _MonthPrice(this.month, String text)
    : amount = TextEditingController(text: text);

  CalendarDate month;
  final TextEditingController amount;
}

class _RecurringFormState extends State<RecurringForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  final _amount = TextEditingController();
  late String? _envelopeKey = widget.existingEnvelopeKey;
  late RecurrenceFrequency _frequency =
      widget.existing?.frequency ?? RecurrenceFrequency.monthly;
  late int _day = widget.existing?.dayOfMonth ?? 1;
  late int _month = widget.existing?.monthOfYear ?? widget.periodStart.month;
  late PricingMode _mode = widget.existing?.pricingMode ?? PricingMode.fixed;
  late CalendarDate? _startDate = widget.existing?.startDate;
  late CalendarDate? _endDate = widget.existing?.endDate;
  final List<_MonthPrice> _monthPrices = [];
  CalendarDate? _priceChangeFrom;
  bool _initialized = false;

  bool get _editing => widget.existing != null;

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

  void _submit() {
    final l10n = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) return;
    if (_envelopeKey == null) return;
    final firstDue = _nextDue ?? widget.periodStart;
    final start = widget.askStartDate
        ? (_startDate ?? firstDue)
        : widget.periodStart;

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
            .showSnackBar(SnackBar(content: Text(l10n.perMonthPricesRequired)));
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
      ),
    );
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
    final fixedPrice = _currentFixedPrice;
    final enteredPrice = Money.tryParse(_amount.text, widget.currency);
    final priceChanged =
        _editing &&
        widget.existing!.pricingMode == PricingMode.fixed &&
        _mode == PricingMode.fixed &&
        enteredPrice != null &&
        enteredPrice != fixedPrice;
    final firstDue = _nextDue;

    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? l10n.editRecurring : l10n.newRecurring),
        actions: [TextButton(onPressed: _submit, child: Text(l10n.save))],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextFormField(
              controller: _name,
              autofocus: !_editing,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.name,
                hintText: l10n.recurringNameHint,
              ),
              validator: (text) =>
                  (text ?? '').trim().isEmpty ? l10n.nameRequired : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _envelopeKey,
              decoration: InputDecoration(labelText: l10n.envelope),
              items: [
                for (final option in widget.envelopes)
                  DropdownMenuItem(
                    value: option.key,
                    child: Row(
                      children: [
                        Icon(
                          envelopeIcon(option.icon),
                          color: envelopeColor(context, option.color),
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(option.name),
                      ],
                    ),
                  ),
              ],
              onChanged: (key) => setState(() => _envelopeKey = key),
              validator: (key) => key == null ? l10n.envelopeRequired : null,
            ),
            const SizedBox(height: 24),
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
              onSelectionChanged: (s) => setState(() => _frequency = s.single),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    isExpanded: true,
                    initialValue: _day,
                    decoration: InputDecoration(labelText: l10n.dueDay),
                    items: [
                      for (var day = 1; day <= 31; day++)
                        DropdownMenuItem(value: day, child: Text('$day')),
                    ],
                    onChanged: (day) => setState(() => _day = day!),
                  ),
                ),
                if (_frequency == RecurrenceFrequency.yearly) ...[
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: _month,
                      decoration: InputDecoration(labelText: l10n.dueMonth),
                      items: [
                        for (var month = 1; month <= 12; month++)
                          DropdownMenuItem(
                            value: month,
                            child: Text(formatMonth(context, month)),
                          ),
                      ],
                      onChanged: (month) => setState(() => _month = month!),
                    ),
                  ),
                ],
              ],
            ),
            if (_day > 28)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.lastDayFallbackHint,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 24),
            Text(l10n.price, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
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
                if (_mode == PricingMode.perMonth && _monthPrices.isEmpty) {
                  _addMonth();
                }
              }),
            ),
            const SizedBox(height: 16),
            if (_mode == PricingMode.fixed) ...[
              AmountField(
                controller: _amount,
                currency: widget.currency,
                label: l10n.amount,
                validator: _validateAmount,
                onChanged: (_) => setState(() {}),
              ),
              if (priceChanged)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.trending_up_rounded),
                  title: Text(l10n.newPriceFrom),
                  subtitle: Text(
                    formatDateWithYear(
                      context,
                      _priceChangeFrom ?? firstDue ?? widget.periodStart,
                    ),
                  ),
                  onTap: () async {
                    final date = await _pickDate(
                      _priceChangeFrom ?? firstDue ?? widget.periodStart,
                    );
                    if (date != null) setState(() => _priceChangeFrom = date);
                  },
                ),
            ] else ...[
              Text(l10n.pricePerMonthHint, style: theme.textTheme.bodySmall),
              for (final (index, price) in _monthPrices.indexed)
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        icon: const Icon(Icons.calendar_month_rounded),
                        label: Text(
                          '${formatMonth(context, price.month.month)} ${price.month.year}',
                        ),
                        onPressed: () async {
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
                      ),
                    ),
                    Expanded(
                      child: AmountField(
                        controller: price.amount,
                        currency: widget.currency,
                        dense: true,
                        validator: _validateAmount,
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.remove,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => setState(() {
                        _monthPrices.removeAt(index).amount.dispose();
                      }),
                    ),
                  ],
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.addMonth),
                  onPressed: _addMonth,
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (widget.askStartDate)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_available_rounded),
                title: Text(l10n.firstPayment),
                subtitle: Text(
                  formatDateWithYear(
                    context,
                    _startDate ?? firstDue ?? widget.periodStart,
                  ),
                ),
                onTap: () async {
                  final date = await _pickDate(
                    _startDate ?? firstDue ?? widget.periodStart,
                  );
                  if (date != null) setState(() => _startDate = date);
                },
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_busy_rounded),
              title: Text(l10n.endDate),
              subtitle: Text(
                _endDate == null
                    ? l10n.noEndDate
                    : formatDateWithYear(context, _endDate!),
              ),
              trailing: _endDate == null
                  ? null
                  : IconButton(
                      tooltip: l10n.remove,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => setState(() => _endDate = null),
                    ),
              onTap: () async {
                final date = await _pickDate(
                  _endDate ?? firstDue ?? widget.periodStart,
                );
                if (date != null) setState(() => _endDate = date);
              },
            ),
          ],
        ),
      ),
    );
  }
}
