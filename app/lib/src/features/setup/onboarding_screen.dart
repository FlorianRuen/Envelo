import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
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
import '../settings/backup_actions.dart';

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

/// The suggested envelopes, in the order of the spec's table. The rest of
/// the income (23 %) is left to allocate.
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
  (name: (l10n) => l10n.templateSavings, icon: 'savings', percent: 10),
];

/// The first name is at most this long (R2).
const maxFirstNameLength = 50;

enum _PeriodChoice { firstOfMonth, payday }

/// An envelope of step 3, kept or dropped.
class _EnvelopeDraft {
  _EnvelopeDraft({this.template, this.customName, required this.icon})
    : amount = TextEditingController();

  /// The suggestion it comes from: its name follows the language until it
  /// is renamed.
  final EnvelopeTemplate? template;
  String? customName;
  final String icon;
  bool kept = true;

  /// Typed by the person: no longer follows the income.
  bool edited = false;
  final TextEditingController amount;

  String name(AppLocalizations l10n) =>
      customName ?? template?.name(l10n) ?? '';
}

/// First launch (spec 0003): a welcome screen, then three short steps (you,
/// the period, the envelopes). Nothing is saved before "Start".
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _stepCount = 3;

  /// 0 is the welcome screen, then the steps 1 to 3.
  int _page = 0;
  Currency? _currency;
  final _name = TextEditingController();
  bool _nameTouched = false;
  final _income = TextEditingController();
  _PeriodChoice _period = _PeriodChoice.firstOfMonth;
  int? _payday;
  final List<_EnvelopeDraft> _envelopes = [
    for (final template in envelopeTemplates)
      _EnvelopeDraft(template: template, icon: template.icon),
  ];
  bool _saving = false;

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
      if (envelope.kept) _parse(envelope.amount),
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
    if (page == 3) _suggestAmounts();
    setState(() => _page = page);
  }

  Future<void> _start() async {
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(repositoryProvider);
    final today = ref.read(todayProvider);
    final payday = _period == _PeriodChoice.payday ? _payday : null;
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
                IncomeDraft(
                  label: l10n.salary,
                  amount: _incomeValue,
                  payDay: payday,
                ),
              ],
            ),
          ],
          envelopes: [
            for (final (index, envelope) in _envelopes.indexed)
              if (envelope.kept)
                EnvelopeDraft(
                  name: envelope.name(l10n),
                  icon: envelope.icon,
                  color: envelopeColors[index % envelopeColors.length],
                  allocation: _parse(envelope.amount),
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
    final Widget body = switch (_page) {
      0 => _Welcome(
        currency: _cur,
        onCurrency: (currency) => setState(() => _currency = currency),
        onStart: () => _go(1),
      ),
      1 => _youStep(context),
      2 => _periodStep(context),
      _ => _envelopesStep(context),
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
        TextField(
          controller: _income,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[\d.,\s]')),
          ],
          onChanged: (_) => setState(() {}),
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
          onChanged: (choice) => setState(() => _period = choice!),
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
          _EnvelopeDraft(customName: name.trim(), icon: 'misc')..edited = true,
        );
      } else {
        envelope.customName = name.trim();
      }
    });
  }

  Widget _envelopesStep(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final left = _incomeValue - _allocated;
    final over = left.isNegative;
    return _step(
      title: l10n.onboardingEnvelopesTitle,
      subtitle: l10n.onboardingEnvelopesHint,
      action: l10n.onboardingStart,
      onAction: _start,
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
        for (final (index, envelope) in _envelopes.indexed)
          _EnvelopeRow(
            key: ObjectKey(envelope),
            name: envelope.name(l10n),
            icon: envelope.icon,
            color: envelopeColors[index % envelopeColors.length],
            currency: _cur,
            amount: envelope.amount,
            kept: envelope.kept,
            onKept: (kept) => setState(() => envelope.kept = kept),
            onAmount: () => setState(() => envelope.edited = true),
            onRename: () => _rename(envelope),
          ),
        // Misc is always there, at 0, and cannot be removed (R4).
        _EnvelopeRow(
          name: l10n.defaultEnvelopeName,
          icon: 'misc',
          color: null,
          currency: _cur,
          kept: true,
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
  });

  final Currency currency;
  final ValueChanged<Currency> onCurrency;
  final VoidCallback onStart;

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
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        width: 72,
                        height: 72,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          borderRadius: BorderRadius.circular(Radii.row),
                        ),
                        child: Icon(
                          Icons.mail_rounded,
                          size: 36,
                          color: theme.colorScheme.onPrimary,
                        ),
                      ),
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
    required this.kept,
    this.amount,
    this.onKept,
    this.onAmount,
    this.onRename,
    super.key,
  });

  final String name;
  final String icon;
  final int? color;
  final Currency currency;
  final bool kept;
  final TextEditingController? amount;
  final ValueChanged<bool>? onKept;
  final VoidCallback? onAmount;
  final VoidCallback? onRename;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
              enabled: kept,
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
            color: kept ? null : muted,
          ),
        ),
      ),
    );
    final keep = onKept == null
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.m),
            child: Icon(Icons.lock_rounded, size: 20, color: muted),
          )
        : Semantics(
            label: l10n.onboardingKeepEnvelope(name),
            child: Switch(value: kept, onChanged: onKept),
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
          child: Opacity(
            opacity: kept ? 1 : 0.6,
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
                          keep,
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
                      keep,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
