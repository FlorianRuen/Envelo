import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../settings/app_settings.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/money.dart';
import '../recurring/recurring_form.dart';
import '../settings/backup_actions.dart';
import '../../widgets/fitted_label.dart';

/// The setup assistant, shown until the budget exists: language and
/// currency, household and incomes, period start, envelopes, subscriptions.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _MemberEntry {
  _MemberEntry({String name = ''})
    : name = TextEditingController(text: name),
      salary = TextEditingController();

  final TextEditingController name;
  final TextEditingController salary;
  int? payDay;

  void dispose() {
    name.dispose();
    salary.dispose();
  }
}

class _EnvelopeEntry {
  _EnvelopeEntry({
    required this.name,
    required this.icon,
    this.selected = false,
    this.templateIndex,
  }) : amount = TextEditingController();

  String name;

  /// Position in the template list, to rename it when the language changes.
  final int? templateIndex;
  final String icon;
  bool selected;
  final TextEditingController amount;
}

enum _PeriodChoice { firstOfMonth, payDay, custom }

class _SetupScreenState extends ConsumerState<SetupScreen> {
  static const _stepCount = 6;

  final _pages = PageController();
  final _formKeys = List.generate(_stepCount, (_) => GlobalKey<FormState>());
  int _step = 0;
  Currency _currency = Currency.eur;
  final List<_MemberEntry> _members = [_MemberEntry()];
  _PeriodChoice _periodChoice = _PeriodChoice.firstOfMonth;
  int _customDay = 1;
  List<_EnvelopeEntry>? _envelopes;
  final List<RecurringFormResult> _recurring = [];
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final templates = _templates(AppLocalizations.of(context));
    if (_envelopes == null) {
      _envelopes = templates;
      return;
    }
    // The language changed: rename the suggested envelopes.
    for (final entry in _envelopes!) {
      if (entry.templateIndex case final index?) {
        entry.name = templates[index].name;
      }
    }
  }

  static List<_EnvelopeEntry> _templates(AppLocalizations l10n) => [
    for (final (index, (name, icon, selected)) in [
      (l10n.templateRent, 'home', true),
      (l10n.templateGroceries, 'groceries', true),
      (l10n.templateEnergy, 'energy', false),
      (l10n.templateInternetPhone, 'internet', false),
      (l10n.templateTransport, 'transport', true),
      (l10n.templateOutings, 'outings', true),
      (l10n.templateSubscriptions, 'subscriptions', false),
      (l10n.templateHealth, 'health', false),
      (l10n.templateSport, 'sport', false),
      (l10n.templateSavings, 'savings', false),
    ].indexed)
      _EnvelopeEntry(
        name: name,
        icon: icon,
        selected: selected,
        templateIndex: index,
      ),
  ];

  @override
  void dispose() {
    _pages.dispose();
    for (final member in _members) {
      member.dispose();
    }
    for (final envelope in _envelopes ?? <_EnvelopeEntry>[]) {
      envelope.amount.dispose();
    }
    super.dispose();
  }

  Money _parse(TextEditingController controller) =>
      Money.tryParse(controller.text, _currency) ?? Money.zero(_currency);

  Money get _income =>
      Money.sum(_members.map((m) => _parse(m.salary)), _currency);

  List<_EnvelopeEntry> get _chosenEnvelopes => [
    for (final entry in _envelopes!)
      if (entry.selected) entry,
  ];

  Money get _allocated =>
      Money.sum(_chosenEnvelopes.map((e) => _parse(e.amount)), _currency);

  int get _periodStartDay => switch (_periodChoice) {
    _PeriodChoice.firstOfMonth => 1,
    _PeriodChoice.payDay => _payDays.firstOrNull ?? 1,
    _PeriodChoice.custom => _customDay,
  };

  List<int> get _payDays => {
    for (final m in _members)
      if (m.payDay != null) m.payDay!,
  }.toList()..sort();

  void _go(int step) {
    if (step > _step && !(_formKeys[_step].currentState?.validate() ?? true)) {
      return;
    }
    setState(() => _step = step);
    _pages.animateToPage(
      step,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Future<void> _finish() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    final today = ref.read(todayProvider);
    final repository = ref.read(repositoryProvider);
    try {
      await repository.completeSetup(
        SetupPlan(
          currency: _currency,
          periodStartDay: _periodStartDay,
          defaultEnvelopeName: l10n.defaultEnvelopeName,
          members: [
            for (final (index, member) in _members.indexed)
              MemberDraft(
                name: member.name.text.trim().isEmpty
                    ? l10n.personNumber(index + 1)
                    : member.name.text.trim(),
                incomes: [
                  IncomeDraft(
                    label: l10n.salary,
                    amount: _parse(member.salary),
                    payDay: member.payDay,
                  ),
                ],
              ),
          ],
          envelopes: [
            for (final entry in _chosenEnvelopes)
              EnvelopeDraft(
                name: entry.name,
                icon: entry.icon,
                color:
                    envelopeColors[_envelopes!.indexOf(entry) %
                        envelopeColors.length],
                allocation: _parse(entry.amount),
              ),
          ],
          recurringRules: [
            for (final rule in _recurring)
              RecurringRuleDraft(
                name: rule.name,
                envelopeName: rule.envelopeKey,
                frequency: rule.frequency,
                dayOfMonth: rule.dayOfMonth,
                monthOfYear: rule.monthOfYear,
                pricingMode: rule.pricingMode,
                prices: rule.prices,
                endDate: rule.endDate,
              ),
          ],
        ),
        today: today,
      );
      await repository.postDueOccurrences(today: today);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final last = _step == _stepCount - 1;
    final steps = [
      _welcomeStep(context),
      _householdStep(context),
      _periodStep(context),
      _envelopesStep(context),
      _recurringStep(context),
      _summaryStep(context),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(value: (_step + 1) / _stepCount),
            Expanded(
              child: PageView(
                controller: _pages,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final (index, step) in steps.indexed)
                    Form(key: _formKeys[index], child: step),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (_step > 0)
                    TextButton(
                      onPressed: () => _go(_step - 1),
                      child: Text(l10n.back),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: _saving
                        ? null
                        : (last ? _finish : () => _go(_step + 1)),
                    child: Text(last ? l10n.startBudgeting : l10n.next),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _page({
    required String title,
    String? subtitle,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          children: [
            Text(title, style: theme.textTheme.headlineSmall),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 24),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _welcomeStep(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsProvider);
    return _page(
      title: l10n.setupWelcomeTitle,
      subtitle: l10n.setupWelcomeBody,
      children: [
        Text(
          l10n.settingsLanguage,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 'fr', label: FittedLabel('Français')),
            ButtonSegment(value: 'en', label: FittedLabel('English')),
          ],
          selected: {
            settings.locale?.languageCode ??
                Localizations.localeOf(context).languageCode,
          },
          onSelectionChanged: (s) => ref
              .read(appSettingsProvider.notifier)
              .setLocale(Locale(s.single)),
        ),
        const SizedBox(height: 24),
        Text(l10n.currency, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        SegmentedButton<Currency>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: Currency.eur, label: FittedLabel('€ EUR')),
            ButtonSegment(value: Currency.usd, label: FittedLabel(r'$ USD')),
          ],
          selected: {_currency},
          onSelectionChanged: (s) => setState(() => _currency = s.single),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.currencyFixedHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 32),
        OutlinedButton.icon(
          icon: const Icon(Icons.restore_rounded),
          label: Text(l10n.restoreBackup),
          onPressed: () => restoreBackup(context, ref),
        ),
      ],
    );
  }

  Widget _householdStep(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _page(
      title: l10n.setupHouseholdTitle,
      subtitle: l10n.setupHouseholdBody,
      children: [
        for (final (index, member) in _members.indexed)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: member.name,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: l10n.firstName,
                            hintText: l10n.personNumber(index + 1),
                          ),
                        ),
                      ),
                      if (_members.length > 1)
                        IconButton(
                          tooltip: l10n.remove,
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(
                            () => _members.removeAt(index).dispose(),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: AmountField(
                          controller: member.salary,
                          currency: _currency,
                          label: l10n.netSalary,
                          onChanged: (_) => setState(() {}),
                          validator: (text) {
                            final value = Money.tryParse(text ?? '', _currency);
                            return value == null || value.isNegative
                                ? l10n.amountInvalid
                                : null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<int?>(
                          isExpanded: true,
                          initialValue: member.payDay,
                          decoration: InputDecoration(labelText: l10n.payDay),
                          items: [
                            DropdownMenuItem(
                              child: Text(
                                l10n.notSet,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            for (var day = 1; day <= 31; day++)
                              DropdownMenuItem(value: day, child: Text('$day')),
                          ],
                          onChanged: (day) => setState(() {
                            member.payDay = day;
                            if (day != null &&
                                _periodChoice == _PeriodChoice.firstOfMonth &&
                                _members.indexOf(member) == 0) {
                              _periodChoice = _PeriodChoice.payDay;
                            }
                          }),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            icon: const Icon(Icons.person_add_rounded),
            label: Text(l10n.addPerson),
            onPressed: () => setState(() => _members.add(_MemberEntry())),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.householdIncome(money(context, _income)),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ],
    );
  }

  Widget _periodStep(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final payDays = _payDays;
    if (_periodChoice == _PeriodChoice.payDay && payDays.isEmpty) {
      _periodChoice = _PeriodChoice.firstOfMonth;
    }
    return _page(
      title: l10n.setupPeriodTitle,
      subtitle: l10n.setupPeriodBody,
      children: [
        RadioGroup<_PeriodChoice>(
          groupValue: _periodChoice,
          onChanged: (choice) => setState(() => _periodChoice = choice!),
          child: Column(
            children: [
              RadioListTile(
                value: _PeriodChoice.firstOfMonth,
                title: Text(l10n.periodFirstOfMonth),
              ),
              if (payDays.isNotEmpty)
                RadioListTile(
                  value: _PeriodChoice.payDay,
                  title: Text(l10n.periodOnPayDay(payDays.first)),
                  subtitle: Text(l10n.periodOnPayDayHint),
                ),
              RadioListTile(
                value: _PeriodChoice.custom,
                title: Text(l10n.periodOtherDay),
                secondary: DropdownButton<int>(
                  value: _customDay,
                  onChanged: (day) => setState(() {
                    _customDay = day!;
                    _periodChoice = _PeriodChoice.custom;
                  }),
                  items: [
                    for (var day = 1; day <= 31; day++)
                      DropdownMenuItem(value: day, child: Text('$day')),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_periodStartDay > 28)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              l10n.lastDayFallbackHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }

  Future<void> _addCustomEnvelope() async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.newEnvelope),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: l10n.name),
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(l10n.add),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.trim().isEmpty) return;
    setState(
      () => _envelopes!.add(
        _EnvelopeEntry(name: name.trim(), icon: 'misc', selected: true),
      ),
    );
  }

  Widget _envelopesStep(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final left = _income - _allocated;
    return _page(
      title: l10n.setupEnvelopesTitle,
      subtitle: l10n.setupEnvelopesBody,
      children: [
        Card(
          color: left.isNegative
              ? theme.colorScheme.errorContainer
              : theme.colorScheme.secondaryContainer,
          child: ListTile(
            title: Text(
              left.isNegative
                  ? l10n.overAllocated(money(context, -left))
                  : l10n.leftToAllocate(money(context, left)),
            ),
            subtitle: Text(
              l10n.incomeAllocated(
                money(context, _income),
                money(context, _allocated),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final entry in _envelopes!)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Checkbox(
                  value: entry.selected,
                  onChanged: (value) =>
                      setState(() => entry.selected = value ?? false),
                ),
                EnvelopeAvatar(icon: entry.icon, color: null, size: 32),
                const SizedBox(width: 12),
                Expanded(child: Text(entry.name)),
                SizedBox(
                  width: 120,
                  child: AmountField(
                    controller: entry.amount,
                    currency: _currency,
                    dense: true,
                    onChanged: (text) => setState(
                      () => entry.selected =
                          entry.selected || text.trim().isNotEmpty,
                    ),
                    validator: (text) {
                      if (!entry.selected || (text ?? '').trim().isEmpty) {
                        return null;
                      }
                      final value = Money.tryParse(text!, _currency);
                      return value == null || value.isNegative
                          ? l10n.amountInvalid
                          : null;
                    },
                  ),
                ),
              ],
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.addEnvelope),
            onPressed: _addCustomEnvelope,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.defaultEnvelopeExplanation(l10n.defaultEnvelopeName),
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  List<EnvelopeOption> get _envelopeOptions {
    final l10n = AppLocalizations.of(context);
    return [
      for (final entry in _chosenEnvelopes)
        EnvelopeOption(key: entry.name, name: entry.name, icon: entry.icon),
      EnvelopeOption(
        key: l10n.defaultEnvelopeName,
        name: l10n.defaultEnvelopeName,
        icon: 'misc',
      ),
    ];
  }

  Future<void> _editRecurring([int? index]) async {
    final today = ref.read(todayProvider);
    final periodStart = PeriodRule(_periodStartDay)
        .periodContaining(today)
        .start;
    final existing = index == null ? null : _recurring[index];
    final result = await showRecurringForm(
      context,
      currency: _currency,
      envelopes: _envelopeOptions,
      periodStart: periodStart,
      askStartDate: false,
      existingEnvelopeKey: existing?.envelopeKey,
      existing: existing == null
          ? null
          : RecurringRule(
              id: 'draft',
              name: existing.name,
              envelopeId: existing.envelopeKey,
              frequency: existing.frequency,
              dayOfMonth: existing.dayOfMonth,
              monthOfYear: existing.monthOfYear,
              startDate: existing.startDate,
              endDate: existing.endDate,
              pricingMode: existing.pricingMode,
              prices: existing.prices,
            ),
    );
    if (result == null) return;
    setState(() {
      if (index == null) {
        _recurring.add(result);
      } else {
        _recurring[index] = result;
      }
    });
  }

  Widget _recurringStep(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _page(
      title: l10n.setupRecurringTitle,
      subtitle: l10n.setupRecurringBody,
      children: [
        for (final (index, rule) in _recurring.indexed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.autorenew_rounded),
            title: Text(rule.name),
            subtitle: Text(
              '${rule.envelopeKey} · ${rule.frequency == RecurrenceFrequency.monthly ? l10n.everyMonthOn(rule.dayOfMonth) : l10n.yearly}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(money(context, rule.prices.last.value)),
                IconButton(
                  tooltip: l10n.remove,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => setState(() => _recurring.removeAt(index)),
                ),
              ],
            ),
            onTap: () => _editRecurring(index),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.newRecurring),
            onPressed: _editRecurring,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.setupRecurringHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _summaryStep(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final left = _income - _allocated;
    return _page(
      title: l10n.setupSummaryTitle,
      subtitle: l10n.setupSummaryBody,
      children: [
        ListTile(
          leading: const Icon(Icons.people_outline_rounded),
          title: Text(l10n.householdIncome(money(context, _income))),
          subtitle: Text(l10n.peopleCount(_members.length)),
        ),
        ListTile(
          leading: const Icon(Icons.event_repeat_rounded),
          title: Text(
            _periodStartDay == 1
                ? l10n.periodFirstOfMonth
                : l10n.periodStartsOnDay(_periodStartDay),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.mail_outline_rounded),
          title: Text(l10n.envelopesCount(_chosenEnvelopes.length + 1)),
          subtitle: Text(
            left.isNegative
                ? l10n.overAllocated(money(context, -left))
                : l10n.leftToAllocate(money(context, left)),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.autorenew_rounded),
          title: Text(l10n.recurringCount(_recurring.length)),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.setupSummaryHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
