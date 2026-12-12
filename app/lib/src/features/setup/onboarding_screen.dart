import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../brand/envelo_mark.dart';
import '../../data/providers.dart';
import '../../formatting/date_format.dart';
import '../../settings/app_settings.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/eyebrow.dart';
import '../../widgets/fitted_label.dart';
import '../../widgets/money.dart';
import '../../widgets/pill.dart';
import '../../widgets/round_icon_button.dart';
import '../home/finish_setup.dart';
import '../import/bank_export_screen.dart';
import '../import/bank_import.dart';
import '../import/review_screen.dart';
import '../settings/backup_actions.dart';
import 'bank_start.dart';

/// The currency to start with, from the phone's language and region
/// (spec 0003, R1): dollars in the United States, euros elsewhere.
Currency defaultCurrencyFor(Locale locale) =>
    locale.countryCode == 'US' ? Currency.usd : Currency.eur;

/// A suggested envelope of the quick start (spec 0003, R4): its icon and
/// its share of the income.
typedef EnvelopeTemplate = ({
  String Function(AppLocalizations l10n) name,
  String icon,
  int percent,
});

/// The suggested envelopes, in the order of the spec's table (spec 0003,
/// R4, amended by spec 0016, R35). The rest of the income (18 %) is left to
/// allocate; Gifts starts at 0, filled when needed.
final List<EnvelopeTemplate> envelopeTemplates = [
  (name: (l10n) => l10n.templateRent, icon: 'home', percent: 30),
  (name: (l10n) => l10n.templateGroceries, icon: 'groceries', percent: 12),
  (name: (l10n) => l10n.templateTransport, icon: 'transport', percent: 8),
  (name: (l10n) => l10n.templateOutings, icon: 'outings', percent: 6),
  (name: (l10n) => l10n.templateEnergy, icon: 'energy', percent: 4),
  (name: (l10n) => l10n.templateInternetPhone, icon: 'internet', percent: 3),
  (
    name: (l10n) => l10n.templateSubscriptions,
    icon: 'subscriptions',
    percent: 2,
  ),
  (name: (l10n) => l10n.templateHealth, icon: 'health', percent: 2),
  (name: (l10n) => l10n.templateInsurance, icon: 'insurance', percent: 3),
  (name: (l10n) => l10n.templateTaxes, icon: 'taxes', percent: 2),
  (name: (l10n) => l10n.templateGifts, icon: giftsIcon, percent: 0),
  (name: (l10n) => l10n.templateSavings, icon: 'savings', percent: 10),
];

/// The first name is at most this long (R2).
const maxFirstNameLength = 50;

enum _PeriodChoice { firstOfMonth, payday }

/// An envelope of step 3. Every one listed is created by Start, at its
/// amount, 0 included (spec 0017, R4).
class _EnvelopeDraft {
  _EnvelopeDraft({
    required this.id,
    this.template,
    this.customName,
    required this.icon,
  }) : amount = TextEditingController();

  /// Its id in the review of a bank export, before it exists.
  final String id;

  /// The suggestion it comes from: its name follows the language until it
  /// is renamed.
  final EnvelopeTemplate? template;
  String? customName;
  final String icon;

  /// Listed in step 3, and created. Always for a template or an envelope
  /// the person added; for one the import creates, while the import uses it
  /// (spec 0017, R6).
  bool listed = true;

  /// Typed by the person: no longer follows the income or the bank export.
  bool edited = false;
  final TextEditingController amount;

  String name(AppLocalizations l10n) =>
      customName ??
      template?.name(l10n) ??
      newImportEnvelopeName(id, l10n) ??
      '';
}

/// First launch (spec 0003): a welcome screen, then three short steps (you,
/// the period, the envelopes). Nothing is saved before "Start".
///
/// From a bank export (spec 0009, R34 to R37), the steps are filled from
/// the files, and a fourth one proposes the recurring payments.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int get _stepCount => _bank == null ? 3 : 4;

  /// 0 is the welcome screen, then the steps 1 to 3, or 4 from a bank
  /// export.
  int _page = 0;
  Currency? _currency;
  final _name = TextEditingController();
  bool _nameTouched = false;
  final _income = TextEditingController();
  _PeriodChoice _period = _PeriodChoice.firstOfMonth;
  int? _payday;
  final List<_EnvelopeDraft> _envelopes = [
    for (final template in envelopeTemplates)
      _EnvelopeDraft(
        id: draftEnvelopeId(template.icon),
        template: template,
        icon: template.icon,
      ),
  ];
  int _added = 0;
  bool _saving = false;

  /// From a bank export: the files and their review (spec 0009).
  BankStart? _bank;

  /// The salaries found (R34), worked out once from the files.
  List<SalaryFound> _salaries = const [];
  final Set<String> _salariesOff = {};

  /// The person typed the income: one income replaces the salaries (R34).
  bool _salariesReplaced = false;

  /// "Place them" (R32): Next waits until each line is placed.
  bool _placing = false;

  /// Misc's amount, proposed from a bank export (R36).
  final _miscAmount = TextEditingController();
  bool _miscEdited = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _currency ??= defaultCurrencyFor(
      View.of(context).platformDispatcher.locale,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _income.dispose();
    for (final envelope in _envelopes) {
      envelope.amount.dispose();
    }
    _miscAmount.dispose();
    _bank?.dispose();
    super.dispose();
  }

  Currency get _cur => _currency!;

  Money _parse(TextEditingController controller) =>
      Money.tryParse(controller.text, _cur) ?? Money.zero(_cur);

  Money get _incomeValue => _parse(_income);

  bool get _youValid =>
      _name.text.trim().isNotEmpty &&
      _name.text.trim().length <= maxFirstNameLength &&
      _incomeValue.isPositive;

  int get _periodStartDay =>
      _period == _PeriodChoice.payday ? (_payday ?? 1) : 1;

  bool get _periodValid =>
      _period == _PeriodChoice.firstOfMonth || _payday != null;

  Money get _allocated => Money.sum([
    for (final envelope in _envelopes)
      if (envelope.listed) _parse(envelope.amount),
    if (_bank != null) _parse(_miscAmount),
  ], _cur);

  /// Fills the amounts the person has not typed from the income (R4).
  void _suggestAmounts() {
    for (final envelope in _envelopes) {
      final template = envelope.template;
      if (envelope.edited || template == null) continue;
      envelope.amount.text = amountInputText(
        context,
        suggestedAllocation(_incomeValue, template.percent),
      );
    }
  }

  void _go(int page) {
    if (page == 3) _bank == null ? _suggestAmounts() : _proposeAmounts();
    setState(() => _page = page);
  }

  // ---------------------------------------------------------------------
  // From a bank export (spec 0009, R34 to R37)

  /// The envelopes about to be created, as the review knows them.
  List<Envelope> _draftEnvelopes(AppLocalizations l10n) => [
    for (final (index, envelope) in _envelopes.indexed)
      if (!isNewImportEnvelope(envelope.id))
        Envelope(
          id: envelope.id,
          name: envelope.name(l10n),
          icon: envelope.icon,
          color: envelopeColors[index % envelopeColors.length],
          sortOrder: index,
        ),
    Envelope(
      id: miscDraftId,
      name: l10n.defaultEnvelopeName,
      icon: 'misc',
      sortOrder: _envelopes.length,
      isDefault: true,
    ),
  ];

  /// The envelopes of step 3 as they are listed, then Misc: what the
  /// import's sheets offer first (spec 0017, R1).
  List<Envelope> _listedEnvelopes(AppLocalizations l10n) => [
    for (final (index, envelope) in _envelopes.indexed)
      if (envelope.listed)
        Envelope(
          id: envelope.id,
          name: envelope.name(l10n),
          icon: envelope.icon,
          color: envelopeColors[index % envelopeColors.length],
          sortOrder: index,
        ),
    Envelope(
      id: miscDraftId,
      name: l10n.defaultEnvelopeName,
      icon: 'misc',
      sortOrder: _envelopes.length,
      isDefault: true,
    ),
  ];

  /// What the sheets offer, in order (spec 0017, R1, R2): used first, an
  /// envelope with an amount above 0 or a line in the sizing period, and
  /// Misc always; then the others, under "No amount".
  ImportSheetEnvelopes _sheetEnvelopes(AppLocalizations l10n) {
    final review = _bank!.review.value;
    final withLines = {
      for (final (i, entry) in review.entries.indexed)
        if (entry.isPlaceable && review.inSizing(i)) ?entry.envelopeId,
    };
    bool used(String id) =>
        id == miscDraftId ||
        withLines.contains(id) ||
        _envelopes.any(
          (e) => e.id == id && e.listed && _parse(e.amount).isPositive,
        );
    return importSheetEnvelopes(_listedEnvelopes(l10n), used: used, l10n: l10n);
  }

  ImportProposals _proposals(BankStart bank) => bank.proposals(
    rule: PeriodRule(_periodStartDay),
    today: ref.read(todayProvider),
    currency: _cur,
    envelopes: _draftEnvelopes(AppLocalizations.of(context)),
  );

  Iterable<SalaryFound> get _salariesOn =>
      _salaries.where((s) => !_salariesOff.contains(s.payeeKey));

  Future<void> _startFromBank() async {
    final l10n = AppLocalizations.of(context);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => BankExportScreen(
          currency: _cur,
          title: l10n.onboardingFromBank,
          onRead: (context, files) {
            Navigator.of(context).pop();
            _useFiles(files);
          },
        ),
      ),
    );
  }

  void _useFiles(BankFilesRead files) {
    final l10n = AppLocalizations.of(context);
    _bank?.dispose();
    final bank = BankStart(files, envelopes: _draftEnvelopes(l10n));
    bank.review.addListener(_reviewChanged);
    _bank = bank;
    _salaries = _proposals(bank).salaries;
    _salariesOff.clear();
    _salariesReplaced = false;
    _placing = false;
    _fillIncome();
    _go(1);
  }

  /// The income field shows the total of the salaries switched on (R34).
  void _fillIncome() {
    if (_salaries.isEmpty || _salariesReplaced) return;
    final total = Money.sum(_salariesOn.map((s) => s.amount), _cur);
    _income.text = total.isPositive ? amountInputText(context, total) : '';
  }

  void _reviewChanged() {
    // A choice in step 4 changes the amounts of step 3 too (spec 0017, R14).
    if (_page >= 3) _proposeAmounts();
    setState(() {});
  }

  /// Fills the amounts the person has not typed from the bank export (R36).
  /// The envelopes the import creates are listed while it uses them, after
  /// the templates and before Withdrawals and Misc (spec 0010, R11; spec
  /// 0017, R5, R6): a line of the sizing period, a ticked recurring
  /// payment, or an amount the person typed.
  void _proposeAmounts() {
    final bank = _bank!;
    // The period chosen in step 2 decides which lines are to place
    // (spec 0010, R1, R2).
    final sizing = bank.files.range!.sizingPeriod(PeriodRule(_periodStartDay));
    if (bank.review.value.sizing != sizing) {
      bank.review.value = bank.review.value.withSizing(sizing);
    }
    final proposed = {
      for (final p in _proposals(bank).envelopeProposals)
        p.envelopeId: p.proposed,
    };
    for (final MapEntry(key: id, value: icon) in newImportEnvelopes.entries) {
      final draft = _envelopes.where((e) => e.id == id).firstOrNull;
      if (draft != null) {
        draft.listed = proposed.containsKey(id) || draft.edited;
        continue;
      }
      if (!proposed.containsKey(id)) continue;
      final withdrawals = _envelopes.indexWhere(
        (e) => e.id == newWithdrawalsEnvelopeId,
      );
      _envelopes.insert(
        withdrawals < 0 ? _envelopes.length : withdrawals,
        _EnvelopeDraft(id: id, icon: icon),
      );
    }
    for (final envelope in _envelopes) {
      final amount = proposed[envelope.id];
      if (!envelope.edited) {
        envelope.amount.text = amount == null
            ? ''
            : amountInputText(context, amount);
      }
    }
    if (!_miscEdited) {
      final amount = proposed[miscDraftId];
      _miscAmount.text = amount == null ? '' : amountInputText(context, amount);
    }
  }

  /// Next on the envelopes: R32's questions first.
  Future<void> _envelopesNext() async {
    final l10n = AppLocalizations.of(context);
    final review = _bank!.review;
    if (review.value.guesses.isNotEmpty) {
      final confirmed = await _ask(
        l10n.importGuessesLeftTitle(review.value.guesses.length),
        cancel: l10n.importCheckThem,
        confirm: l10n.importTheyLookRight,
      );
      if (!confirmed) return;
      review.value = review.value.confirmAllGuesses();
    }
    if (review.value.toCheck.isNotEmpty && mounted) {
      final choice = await askToCheckLeft(
        context,
        count: review.value.toCheck.length,
        misc: l10n.defaultEnvelopeName,
      );
      switch (choice) {
        case ToCheckChoice.place:
          setState(() => _placing = true);
          return;
        case ToCheckChoice.ignore:
          review.value = review.value.ignoreRest();
        case ToCheckChoice.misc:
          review.value = review.value.putToCheckIn(miscDraftId);
      }
    }
    if (mounted) _go(4);
  }

  Future<bool> _ask(
    String title, {
    required String cancel,
    required String confirm,
  }) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(confirm),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _openPayee(PayeeGroup group) => showAppSheet<void>(
    context,
    (context) => ImportPayeeSheet(
      review: _bank!.review,
      indexes: group.indexes,
      envelopes: _sheetEnvelopes(AppLocalizations.of(context)),
    ),
  );

  /// The sheet of a Recurring row of step 4: every line of the payee moves
  /// (spec 0017, R10, R14).
  Future<void> _openRecurring(RecurringCandidate candidate) {
    final review = _bank!.review;
    return showAppSheet<void>(
      context,
      (context) => ImportPayeeSheet(
        review: review,
        indexes: recurringSheetLines(review.value, candidate.payeeKey),
        envelopes: _sheetEnvelopes(AppLocalizations.of(context)),
        wholePayee: true,
      ),
    );
  }

  /// The envelope [id] is created by Start: Misc, or listed in step 3.
  bool _created(String? id) =>
      id == miscDraftId || _envelopes.any((e) => e.id == id && e.listed);

  /// The name of the envelope [id] will be saved in: Misc when it is not
  /// listed.
  String _envelopeNameOf(String? id, AppLocalizations l10n) =>
      _envelopes.where((e) => e.id == id && e.listed).firstOrNull?.name(l10n) ??
      l10n.defaultEnvelopeName;

  /// The icon of the listed envelope [id], if any.
  String? _envelopeIconOf(String? id) =>
      _envelopes.where((e) => e.id == id && e.listed).firstOrNull?.icon;

  Future<void> _start() async {
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(repositoryProvider);
    final today = ref.read(todayProvider);
    // Read now: once the budget exists, this screen goes away.
    final finishSetup = ref.read(finishSetupProvider.notifier);
    final payday = _period == _PeriodChoice.payday ? _payday : null;
    final bank = _bank;
    final proposals = bank == null ? null : _proposals(bank);
    setState(() => _saving = true);
    try {
      await repository.completeSetup(
        SetupPlan(
          currency: _cur,
          periodStartDay: _periodStartDay,
          defaultEnvelopeName: l10n.defaultEnvelopeName,
          // One member, named with the first name, with the whole income
          // (Q4). Adding people later splits it.
          members: [
            MemberDraft(
              name: _name.text.trim(),
              incomes: [
                if (bank != null &&
                    !_salariesReplaced &&
                    _salariesOn.isNotEmpty)
                  for (final salary in _salariesOn)
                    IncomeDraft(
                      label: salary.payee,
                      amount: salary.amount,
                      payDay: salary.payDay,
                      payeeKey: salary.payeeKey,
                    )
                else
                  IncomeDraft(
                    label: l10n.salary,
                    amount: _incomeValue,
                    payDay: payday,
                  ),
              ],
            ),
          ],
          envelopes: [
            // Every envelope listed, at its amount, 0 included (spec 0017,
            // R4).
            for (final (index, envelope) in _envelopes.indexed)
              if (envelope.listed)
                EnvelopeDraft(
                  name: envelope.name(l10n),
                  icon: envelope.icon,
                  color: envelopeColors[index % envelopeColors.length],
                  allocation: _parse(envelope.amount),
                ),
          ],
          recurringRules: [
            if (proposals != null)
              for (final p
                  in proposals.recurring.whereType<NewRecurringProposal>())
                if (bank!.choices.recurringTicked(p))
                  RecurringRuleDraft(
                    name: p.candidate.payee,
                    envelopeName: _envelopeNameOf(p.candidate.envelopeId, l10n),
                    // Spec 0016, R32.
                    frequency: p.candidate.frequency,
                    dayOfMonth: p.candidate.dayOfMonth,
                    monthOfYear: p.candidate.monthOfYear,
                    startDate: p.startDate,
                    prices: [Effective(p.startDate, p.candidate.amount)],
                    payeeKey: p.candidate.payeeKey,
                    // Spec 0016, R8.
                    isSubscription: p.candidate.isSubscriptionIn(
                      _envelopeIconOf(p.candidate.envelopeId) ?? 'misc',
                    ),
                  ),
          ],
          payeeRules: {
            if (bank != null)
              for (final MapEntry(:key, :value)
                  in bank.review.value.newRules.entries)
                // A rule to an envelope not created is not saved (spec
                // 0017, R3).
                if (_created(value)) key: _envelopeNameOf(value, l10n),
          },
          defaultAllocation: bank == null ? null : _parse(_miscAmount),
        ),
        today: today,
      );
      // Home then suggests the rest (R7).
      await finishSetup.start();
      await repository.postDueOccurrences(today: today);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget body = switch (_page) {
      0 => _Welcome(
        currency: _cur,
        onCurrency: (currency) => setState(() => _currency = currency),
        onStart: () {
          // Get started is the quick start of spec 0003, without the files.
          if (_bank != null) {
            _bank!.dispose();
            _bank = null;
            _salaries = const [];
            _envelopes.removeWhere((e) => isNewImportEnvelope(e.id));
          }
          _go(1);
        },
        onStartFromBank: _startFromBank,
      ),
      1 => _youStep(context),
      2 => _periodStep(context),
      3 => _envelopesStep(context),
      _ => _recurringStep(context),
    };
    return PopScope(
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(_page - 1);
      },
      child: Scaffold(body: SafeArea(child: body)),
    );
  }

  /// A step: back, "Step 1 of 3", the title, what it asks, then the button
  /// at the bottom, always reachable (spec 0003, R6).
  Widget _step({
    required String title,
    String? subtitle,
    required List<Widget> children,
    Widget? footer,
    required String action,
    required VoidCallback? onAction,
  }) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.screen,
                Space.m,
                Space.screen,
                0,
              ),
              child: Row(
                children: [
                  RoundIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: l10n.back,
                    onPressed: () => _go(_page - 1),
                  ),
                  const SizedBox(width: Space.l),
                  Expanded(
                    child: _Progress(step: _page, total: _stepCount),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  Space.screen,
                  Space.xl,
                  Space.screen,
                  Space.xl,
                ),
                children: [
                  Semantics(
                    header: true,
                    child: _Headline(
                      title,
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: Space.s),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: Space.xl),
                  ...children,
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.screen,
                Space.s,
                Space.screen,
                Space.l,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ?footer,
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                    ),
                    onPressed: _saving ? null : onAction,
                    child: Text(action),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _youStep(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final nameMissing = _nameTouched && _name.text.trim().isEmpty;
    return _step(
      title: l10n.onboardingYouTitle,
      action: l10n.next,
      onAction: _youValid ? () => _go(2) : null,
      children: [
        TextField(
          controller: _name,
          autofocus: true,
          maxLength: maxFirstNameLength,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() => _nameTouched = true),
          decoration: InputDecoration(
            labelText: l10n.onboardingNameLabel,
            errorText: nameMissing ? l10n.onboardingNameRequired : null,
            counterText: '',
          ),
        ),
        const SizedBox(height: Space.xl),
        Text(l10n.onboardingIncomeTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: Space.s),
        if (!_salariesReplaced)
          for (final salary in _salaries)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: !_salariesOff.contains(salary.payeeKey),
              onChanged: (on) => setState(() {
                on
                    ? _salariesOff.remove(salary.payeeKey)
                    : _salariesOff.add(salary.payeeKey);
                _fillIncome();
              }),
              title: Text(
                l10n.importSalaryLine(
                  salary.payee,
                  money(context, salary.amount),
                  formatDayOfMonth(context, salary.payDay),
                ),
              ),
            ),
        TextField(
          controller: _income,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[\d.,\s]')),
          ],
          onChanged: (_) => setState(() => _salariesReplaced = true),
          style: theme.textTheme.headlineMedium,
          decoration: InputDecoration(
            hintText: '0',
            suffixText: currencySymbol(context, _cur),
            suffixStyle: theme.textTheme.headlineSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            helperText: l10n.onboardingIncomeHint,
            helperMaxLines: 3,
          ),
        ),
      ],
    );
  }

  /// The largest salary found, whose day the period step suggests.
  SalaryFound? get _mainSalary => _salariesOn.isEmpty
      ? null
      : _salariesOn.reduce((a, b) => a.amount >= b.amount ? a : b);

  Widget _periodStep(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final next = PeriodRule(_periodStartDay)
        .periodContaining(today)
        .end
        .addDays(1);
    return _step(
      title: l10n.onboardingPeriodTitle,
      action: l10n.next,
      onAction: _periodValid ? () => _go(3) : null,
      children: [
        RadioGroup<_PeriodChoice>(
          groupValue: _period,
          onChanged: (choice) => setState(() {
            _period = choice!;
            // The day of the salary found, suggested (R35).
            if (choice == _PeriodChoice.payday && _payday == null) {
              _payday = _mainSalary?.payDay;
            }
          }),
          child: Column(
            children: [
              for (final (choice, label) in [
                (_PeriodChoice.firstOfMonth, l10n.onboardingPeriodFirst),
                (_PeriodChoice.payday, l10n.onboardingPeriodPayday),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.s),
                  child: Material(
                    color: theme.colorScheme.surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Radii.row),
                      side: _period == choice
                          ? BorderSide(
                              color: theme.colorScheme.primary,
                              width: 2,
                            )
                          : BorderSide.none,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: RadioListTile<_PeriodChoice>(
                      value: choice,
                      title: Text(label),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_mainSalary case final salary?)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.m),
            child: Text(
              l10n.importSalaryDay(formatDayOfMonth(context, salary.payDay)),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        if (_period == _PeriodChoice.payday) ...[
          const SizedBox(height: Space.l),
          Text(l10n.onboardingPaydayDay, style: theme.textTheme.titleMedium),
          const SizedBox(height: Space.m),
          _DayPicker(
            selected: _payday,
            onSelected: (day) => setState(() => _payday = day),
          ),
        ],
        if (_periodValid) ...[
          const SizedBox(height: Space.xl),
          Row(
            children: [
              Icon(
                Icons.event_repeat_rounded,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Text(
                  l10n.onboardingPeriodNext(formatLongDate(context, next)),
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          if (_periodStartDay > 28) ...[
            const SizedBox(height: Space.s),
            Text(
              l10n.lastDayFallbackHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ],
    );
  }

  Future<void> _rename(_EnvelopeDraft? envelope) async {
    final l10n = AppLocalizations.of(context);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _NameDialog(
        title: envelope == null ? l10n.newEnvelope : l10n.rename,
        action: envelope == null ? l10n.add : l10n.save,
        initial: envelope?.name(l10n) ?? '',
      ),
    );
    if (!mounted || name == null || name.trim().isEmpty) return;
    setState(() {
      if (envelope == null) {
        _envelopes.add(
          _EnvelopeDraft(
            id: draftEnvelopeId('${_added++}'),
            customName: name.trim(),
            icon: 'misc',
          )..edited = true,
        );
      } else {
        envelope.customName = name.trim();
      }
    });
  }

  /// The guesses and the lines to check, one row per payee, above the
  /// envelopes (R36; spec 0010, R5 to R7).
  List<Widget> _bankLines(BuildContext context, ImportReview review) {
    final l10n = AppLocalizations.of(context);
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: Semantics(header: true, child: Eyebrow(text)),
    );
    Widget payee(PayeeGroup group, {Widget? trailing}) {
      final id = group.envelopeId;
      final envelope = _listedEnvelopes(l10n)
          .where((e) => e.id == id)
          .firstOrNull;
      return ImportPayeeTile(
        group: group,
        envelopeName: id == null ? null : _envelopeNameOf(id, l10n),
        envelopeIcon: envelope?.icon ?? newImportEnvelopes[id],
        envelopeColor: envelope?.color,
        trailing: trailing,
        onTap: () => _openPayee(group),
      );
    }

    final notifier = _bank!.review;
    return [
      if (review.guesses.isNotEmpty) ...[
        heading(l10n.importGuesses),
        for (final group in review.guessGroups)
          payee(
            group,
            trailing: TextButton(
              onPressed: () =>
                  notifier.value = notifier.value.confirmGroup(group),
              child: Text(l10n.importLooksRight),
            ),
          ),
        const SizedBox(height: Space.l),
      ],
      if (review.toCheck.isNotEmpty) ...[
        heading(l10n.importToCheck),
        for (final group in review.toCheckGroups) payee(group),
        // "Ignore the rest" too (spec 0016, R7).
        ToCheckActions(
          review: notifier,
          miscId: miscDraftId,
          miscName: l10n.defaultEnvelopeName,
        ),
        const SizedBox(height: Space.l),
      ],
    ];
  }

  /// Step 4 from a bank export: the recurring payments found (R37).
  Widget _recurringStep(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bank = _bank!;
    final proposals = _proposals(bank).recurring;
    return _step(
      title: l10n.importRecurringTitle,
      // Counted once (spec 0017, R11).
      subtitle: proposals.isEmpty ? null : l10n.importRecurringPartOfEnvelope,
      action: l10n.onboardingStart,
      onAction: _start,
      children: [
        for (final proposal in proposals)
          ImportRecurringTile(
            candidate: proposal.candidate,
            ticked: bank.choices.recurringTicked(proposal),
            // A ticked payment makes the envelope the import creates for
            // it used (spec 0017, R6).
            onTick: () => setState(() {
              bank.choices = bank.choices.toggleRecurring(proposal);
              _proposeAmounts();
            }),
            lines: [
              ...newRecurringLines(
                context,
                proposal.candidate,
                envelopeIcon:
                    _envelopeIconOf(proposal.candidate.envelopeId) ?? 'misc',
              ),
              importRecurringEnvelopeLine(
                l10n,
                proposal.candidate,
                envelopeName: _created(proposal.candidate.envelopeId)
                    ? _envelopeNameOf(proposal.candidate.envelopeId, l10n)
                    : null,
                misc: l10n.defaultEnvelopeName,
              ),
            ],
            onOpen: () => _openRecurring(proposal.candidate),
          ),
      ],
    );
  }

  Widget _envelopesStep(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final left = _incomeValue - _allocated;
    final over = left.isNegative;
    final bank = _bank;
    final review = bank?.review.value;
    return _step(
      title: l10n.onboardingEnvelopesTitle,
      subtitle: l10n.onboardingEnvelopesHint,
      action: bank == null ? l10n.onboardingStart : l10n.next,
      onAction: bank == null
          ? _start
          : (_placing && review!.toCheck.isNotEmpty ? null : _envelopesNext),
      footer: Padding(
        padding: const EdgeInsets.only(bottom: Space.m),
        child: Semantics(
          liveRegion: true,
          child: Text(
            over
                ? l10n.onboardingOverAllocated(money(context, -left))
                : l10n.onboardingLeftToAllocate(money(context, left)),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: over ? theme.extension<BudgetColors>()!.overspent : null,
            ),
          ),
        ),
      ),
      children: [
        if (review != null) ..._bankLines(context, review),
        // No switch: every envelope listed is created (spec 0017, R4).
        for (final (index, envelope) in _envelopes.indexed)
          if (envelope.listed)
            _EnvelopeRow(
              key: ObjectKey(envelope),
              name: envelope.name(l10n),
              icon: envelope.icon,
              color: envelopeColors[index % envelopeColors.length],
              currency: _cur,
              amount: envelope.amount,
              onAmount: () => setState(() => envelope.edited = true),
              onRename: () => _rename(envelope),
            ),
        // Misc is always there and cannot be renamed (R4); at 0, unless a
        // bank export proposes an amount (spec 0009, R36).
        _EnvelopeRow(
          name: l10n.defaultEnvelopeName,
          icon: 'misc',
          color: null,
          currency: _cur,
          amount: bank == null ? null : _miscAmount,
          onAmount: () => setState(() => _miscEdited = true),
        ),
        const SizedBox(height: Space.xs),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.addEnvelope),
            onPressed: () => _rename(null),
          ),
        ),
      ],
    );
  }
}

/// A title of the quick start. Already large, it grows up to 150 % with the
/// system text size, so that its words fit on a line ("Commençons" would
/// break in the middle at 200 %).
class _Headline extends StatelessWidget {
  const _Headline(this.text, {required this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.5,
    child: Text(text, style: style),
  );
}

/// Asks for an envelope's name. It owns its text controller, which lives
/// until the dialog has finished closing.
class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.action,
    required this.initial,
  });

  final String title;
  final String action;
  final String initial;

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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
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
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(widget.action),
        ),
      ],
    );
  }
}

/// "Step 1 of 3", with a bar of three segments.
class _Progress extends StatelessWidget {
  const _Progress({required this.step, required this.total});

  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Eyebrow(l10n.onboardingStep(step, total)),
        const SizedBox(height: Space.s),
        ExcludeSemantics(
          child: Row(
            children: [
              for (var i = 1; i <= total; i++) ...[
                if (i > 1) const SizedBox(width: Space.xs),
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      color: i <= step
                          ? colors.primary
                          : colors.surfaceContainerHighest,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// The welcome screen (R1): what Envelo does, "Get started", restore a
/// backup, and the language and currency, from the phone.
class _Welcome extends ConsumerWidget {
  const _Welcome({
    required this.currency,
    required this.onCurrency,
    required this.onStart,
    required this.onStartFromBank,
  });

  final Currency currency;
  final ValueChanged<Currency> onCurrency;
  final VoidCallback onStart;

  /// The quick start from a bank export (spec 0009, R2).
  final VoidCallback onStartFromBank;

  static String _languageName(String code) =>
      code == 'fr' ? 'Français' : 'English';

  Future<void> _change(BuildContext context, WidgetRef ref) =>
      showAppSheet<void>(
        context,
        (context) =>
            _LanguageCurrencySheet(currency: currency, onCurrency: onCurrency),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.xl,
                  Space.l,
                  Space.xl,
                  Space.l,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Pill(
                        label:
                            '${_languageName(language)} · '
                            '${currencySymbol(context, currency)}',
                        icon: Icons.translate_rounded,
                        onTap: () => _change(context, ref),
                      ),
                    ),
                    const Spacer(),
                    const Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: EnveloLogo(size: 72),
                    ),
                    const SizedBox(height: Space.xl),
                    Eyebrow(l10n.appTitle),
                    const SizedBox(height: Space.s),
                    Semantics(
                      header: true,
                      child: _Headline(
                        l10n.onboardingWelcomeTitle,
                        style: theme.textTheme.headlineLarge,
                      ),
                    ),
                    const SizedBox(height: Space.m),
                    Text(
                      l10n.onboardingWelcomeBody,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(height: Space.xl),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                      onPressed: onStart,
                      child: Text(l10n.onboardingGetStarted),
                    ),
                    const SizedBox(height: Space.s),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: onStartFromBank,
                      child: Text(l10n.onboardingFromBank),
                    ),
                    const SizedBox(height: Space.s),
                    TextButton(
                      onPressed: () => restoreBackup(context, ref),
                      child: Text(l10n.onboardingRestore),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Language and currency, opened from the welcome screen.
class _LanguageCurrencySheet extends ConsumerStatefulWidget {
  const _LanguageCurrencySheet({
    required this.currency,
    required this.onCurrency,
  });

  final Currency currency;
  final ValueChanged<Currency> onCurrency;

  @override
  ConsumerState<_LanguageCurrencySheet> createState() =>
      _LanguageCurrencySheetState();
}

class _LanguageCurrencySheetState
    extends ConsumerState<_LanguageCurrencySheet> {
  late Currency _currency = widget.currency;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.onboardingLanguageCurrency,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: Space.xl),
          Eyebrow(l10n.settingsLanguage),
          const SizedBox(height: Space.s),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'fr', label: FittedLabel('Français')),
              ButtonSegment(value: 'en', label: FittedLabel('English')),
            ],
            selected: {Localizations.localeOf(context).languageCode},
            onSelectionChanged: (s) => ref
                .read(appSettingsProvider.notifier)
                .setLocale(Locale(s.single)),
          ),
          const SizedBox(height: Space.xl),
          Eyebrow(l10n.currency),
          const SizedBox(height: Space.s),
          SegmentedButton<Currency>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: Currency.eur, label: FittedLabel('€ EUR')),
              ButtonSegment(value: Currency.usd, label: FittedLabel(r'$ USD')),
            ],
            selected: {_currency},
            onSelectionChanged: (s) {
              setState(() => _currency = s.single);
              widget.onCurrency(s.single);
            },
          ),
          const SizedBox(height: Space.s),
          Text(
            l10n.currencyFixedHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// The days 1 to 31, to say which day the pay comes (R3).
class _DayPicker extends StatelessWidget {
  const _DayPicker({required this.selected, required this.onSelected});

  final int? selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.5,
      child: Wrap(
        spacing: Space.xs,
        runSpacing: Space.xs,
        children: [
          for (var day = 1; day <= 31; day++)
            Semantics(
              button: true,
              selected: day == selected,
              child: InkResponse(
                onTap: () => onSelected(day),
                radius: 26,
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: day == selected
                        ? colors.onSurface
                        : colors.surfaceContainerLow,
                  ),
                  child: Text(
                    '$day',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: day == selected
                          ? colors.surface
                          : colors.onSurface,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// An envelope of step 3: its icon, its name (tap to rename), its amount,
/// and a switch to keep it. Without [amount], the row is Misc: always kept,
/// at 0.
class _EnvelopeRow extends StatelessWidget {
  const _EnvelopeRow({
    required this.name,
    required this.icon,
    required this.color,
    required this.currency,
    this.amount,
    this.onAmount,
    this.onRename,
    super.key,
  });

  final String name;
  final String icon;
  final int? color;
  final Currency currency;
  final TextEditingController? amount;
  final VoidCallback? onAmount;
  final VoidCallback? onRename;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final amountField = amount == null
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.s),
            child: Text(
              money(context, Money.zero(currency)),
              style: theme.textTheme.titleSmall?.copyWith(color: muted),
            ),
          )
        : SizedBox(
            width: large ? double.infinity : 120,
            child: TextField(
              controller: amount,
              textAlign: TextAlign.end,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d.,\s]')),
              ],
              onChanged: (_) => onAmount?.call(),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: '0',
                suffixText: currencySymbol(context, currency),
              ),
            ),
          );
    final title = InkWell(
      onTap: onRename,
      borderRadius: BorderRadius.circular(Radii.field),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.s),
        child: Text(
          name,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Radii.row),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.m,
            Space.s,
            Space.s,
            Space.s,
          ),
          child: large
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        EnvelopeAvatar(
                          icon: icon,
                          color: color,
                          size: 36,
                          square: true,
                        ),
                        const SizedBox(width: Space.m),
                        Expanded(child: title),
                      ],
                    ),
                    amountField,
                  ],
                )
              : Row(
                  children: [
                    EnvelopeAvatar(
                      icon: icon,
                      color: color,
                      size: 36,
                      square: true,
                    ),
                    const SizedBox(width: Space.m),
                    Expanded(child: title),
                    const SizedBox(width: Space.s),
                    amountField,
                  ],
                ),
        ),
      ),
    );
  }
}
