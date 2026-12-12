import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:envelo_import/envelo_import.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../formatting/date_format.dart';
import '../../routing/router.dart';
import '../../theme/tokens.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/eyebrow.dart';
import '../../widgets/money.dart';
import 'bank_export_screen.dart';
import 'bank_import.dart';
import 'columns_screen.dart';

/// Settings → Data and backup → Import → From a bank export, for the
/// budget that exists.
class SettingsBankExport extends ConsumerWidget {
  const SettingsBankExport({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(snapshotProvider).value;
    if (snapshot == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return BankExportScreen(
      currency: snapshot.currency,
      onRead: (context, files) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => ImportReviewScreen(files: files),
        ),
      ),
    );
  }
}

/// The review of an import into an existing budget (spec 0009, R31 to
/// R33): what the files say, what Envelo proposes, and Apply.
class ImportReviewScreen extends ConsumerStatefulWidget {
  const ImportReviewScreen({required this.files, super.key});

  final BankFilesRead files;

  @override
  ConsumerState<ImportReviewScreen> createState() => _ImportReviewScreenState();
}

class _ImportReviewScreenState extends ConsumerState<ImportReviewScreen> {
  late BankFilesRead _files = widget.files;
  late final ValueNotifier<ImportReview> _review = ValueNotifier(
    _analyze(_files),
  )..addListener(_changed);
  var _choices = const ImportChoices();
  var _placing = false;
  var _applying = false;

  ImportReview _analyze(BankFilesRead files) {
    final snapshot = ref.read(snapshotProvider).value!;
    return ImportReview.analyze(
      files.lines,
      envelopes: snapshot.data.envelopes,
      rules: snapshot.payeeRules,
      // A recurring payee goes to the envelope of the recurring payment it
      // matches, or to Misc for now (spec 0017, R9).
      recurringRules: snapshot.data.recurringRules,
      // Only the sizing period's lines are to place (spec 0010, R2).
      sizing: files.range?.sizingPeriod(snapshot.periodRule),
    );
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _review.dispose();
    super.dispose();
  }

  Future<bool> _confirmDiscard() async {
    final l10n = AppLocalizations.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.importDiscardTitle),
        content: Text(l10n.importDiscardBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.importDiscard),
          ),
        ],
      ),
    );
    return discard ?? false;
  }

  Future<void> _changeColumns() async {
    final index = _files.firstCsv;
    if (index == null) return;
    final file = _files.files[index];
    final preview = previewCsv(file.content, mapping: _files.mappings[index]);
    if (preview == null) return;
    final mapping = await Navigator.of(context).push<CsvMapping>(
      MaterialPageRoute(builder: (context) => ColumnsScreen(preview: preview)),
    );
    if (mapping == null || !mounted) return;
    final snapshot = ref.read(snapshotProvider).value!;
    final store = ref.read(csvMappingStoreProvider);
    await store.save(preview, mapping);
    final result = readFilesWithStore(
      _files.files,
      snapshot.currency,
      store,
      chosen: {index: mapping},
    );
    if (result is FilesReadOk && result.files.lines.isNotEmpty) {
      _files = result.files;
      _choices = const ImportChoices();
      _review.value = _analyze(_files);
    }
  }

  Future<void> _apply(BudgetSnapshot snapshot) async {
    final l10n = AppLocalizations.of(context);
    var review = _review.value;
    if (review.guesses.isNotEmpty) {
      final confirmed = await _ask(
        l10n.importGuessesLeftTitle(review.guesses.length),
        cancel: l10n.importCheckThem,
        confirm: l10n.importTheyLookRight,
      );
      if (!confirmed) return;
      review = review.confirmAllGuesses();
      _review.value = review;
    }
    if (review.toCheck.isNotEmpty && mounted) {
      final choice = await askToCheckLeft(
        context,
        count: review.toCheck.length,
        misc: snapshot.defaultEnvelope.name,
      );
      switch (choice) {
        case ToCheckChoice.place:
          setState(() => _placing = true);
          return;
        case ToCheckChoice.ignore:
          review = review.ignoreRest();
        case ToCheckChoice.misc:
          review = review.putToCheckIn(snapshot.defaultEnvelope.id);
      }
      _review.value = review;
    }
    if (!mounted) return;
    setState(() => _applying = true);
    final today = ref.read(todayProvider);
    final proposals = proposalsFor(
      snapshot,
      review,
      _files.range!,
      today,
      choices: _choices,
    );
    final plan = planFor(
      proposals,
      _choices,
      review,
      snapshot: snapshot,
      l10n: l10n,
    );
    final result = await ref
        .read(repositoryProvider)
        .applyImport(plan, today: today);
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (context) => ImportSummaryScreen(result: result),
      ),
    );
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

  List<Envelope> _activeEnvelopes(BudgetSnapshot snapshot) => [
    for (final e in snapshot.data.envelopes)
      if (e.archivedOn == null) e,
  ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  ImportProposals _proposals(BudgetSnapshot snapshot) => proposalsFor(
    snapshot,
    _review.value,
    _files.range!,
    ref.read(todayProvider),
    choices: _choices,
  );

  /// Every envelope of the budget not archived and every one the import
  /// can create; used first: in the current period for the budget's (spec
  /// 0017, R16), by the import for the others (R6) (R1, R2).
  ImportSheetEnvelopes _sheetEnvelopes(BudgetSnapshot snapshot) {
    final today = ref.read(todayProvider);
    final summary = BudgetEngine.summarize(
      snapshot.data,
      snapshot.periodOf(today),
      today: today,
    );
    final used = {for (final e in summary.usedEnvelopes) e.envelope.id};
    final proposed = {
      for (final p in _proposals(snapshot).envelopeProposals) p.envelopeId,
    };
    return importSheetEnvelopes(
      _activeEnvelopes(snapshot),
      used: (id) =>
          isNewImportEnvelope(id) ? proposed.contains(id) : used.contains(id),
      l10n: AppLocalizations.of(context),
    );
  }

  Future<void> _openLine(int index, BudgetSnapshot snapshot) =>
      showAppSheet<void>(
        context,
        (context) => ImportLineSheet(
          review: _review,
          index: index,
          envelopes: _sheetEnvelopes(snapshot),
          currency: snapshot.currency,
        ),
      );

  Future<void> _openPayee(PayeeGroup group, BudgetSnapshot snapshot) =>
      showAppSheet<void>(
        context,
        (context) => ImportPayeeSheet(
          review: _review,
          indexes: group.indexes,
          envelopes: _sheetEnvelopes(snapshot),
        ),
      );

  /// A Recurring row's sheet: every line of the payee moves (spec 0017,
  /// R10, R12).
  Future<void> _openRecurring(
    RecurringCandidate candidate,
    BudgetSnapshot snapshot,
  ) => showAppSheet<void>(
    context,
    (context) => ImportPayeeSheet(
      review: _review,
      indexes: recurringSheetLines(_review.value, candidate.payeeKey),
      envelopes: _sheetEnvelopes(snapshot),
      wholePayee: true,
    ),
  );

  Future<void> _openBreakdown(
    EnvelopeProposal proposal,
    BudgetSnapshot snapshot,
  ) => showAppSheet<void>(
    context,
    (context) => _BreakdownSheet(
      review: _review,
      envelopeId: proposal.envelopeId,
      icon: importEnvelopeIcon(snapshot, proposal.envelopeId),
      proposalOf: (review) =>
          proposalsFor(
                snapshot,
                review,
                _files.range!,
                ref.read(todayProvider),
                choices: _choices,
              ).envelopeProposals
              .where((p) => p.envelopeId == proposal.envelopeId)
              .firstOrNull,
      name: _envelopeName(proposal.envelopeId, snapshot),
      onOpenLine: (index) => _openLine(index, snapshot),
    ),
  );

  String _envelopeName(String id, BudgetSnapshot snapshot) =>
      newImportEnvelopeName(id, AppLocalizations.of(context)) ??
      snapshot.envelope(id)?.name ??
      '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    final range = _files.range;
    if (snapshot == null || range == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final today = ref.watch(todayProvider);
    final review = _review.value;
    final proposals = proposalsFor(
      snapshot,
      review,
      range,
      today,
      choices: _choices,
    );
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(0, Space.l, 0, Space.s),
      child: Semantics(header: true, child: Eyebrow(text)),
    );

    Widget payeeTile(PayeeGroup group, {Widget? trailing, String? reason}) {
      final id = group.envelopeId;
      final envelope = snapshot.envelope(id ?? '');
      return ImportPayeeTile(
        group: group,
        envelopeName: id == null ? null : _envelopeName(id, snapshot),
        envelopeIcon: envelope?.icon ?? newImportEnvelopes[id],
        envelopeColor: envelope?.color,
        reason: reason,
        trailing: trailing,
        onTap: () => _openPayee(group, snapshot),
      );
    }

    // Card totals and own transfers: ignored by default, ticked back here.
    final ignorable = [
      for (final (i, e) in review.entries.indexed)
        if (e.kind == ImportLineKind.cardTotal ||
            e.kind == ImportLineKind.ownTransfer)
          i,
    ];
    final envelopes = proposals.envelopeProposals;
    final recurring = proposals.recurring;
    final incomes = proposals.incomeChanges;
    final nothing =
        envelopes.every((p) => p.proposed == null) &&
        recurring.isEmpty &&
        incomes.isEmpty &&
        review.toCheck.isEmpty &&
        review.guesses.isEmpty;
    final canApply =
        !_applying && !nothing && (!_placing || review.toCheck.isEmpty);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirmDiscard()) navigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.importSourceBank),
          actions: [
            if (_files.firstCsv != null)
              TextButton(
                onPressed: _changeColumns,
                child: Text(l10n.importColumnsTitle),
              ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Space.screen),
            child: FilledButton(
              onPressed: canApply ? () => _apply(snapshot) : null,
              child: Text(l10n.importApply),
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.symmetric(horizontal: Space.screen),
          children: [
            const SizedBox(height: Space.s),
            Text(
              l10n.importSummary(
                _files.lines.length,
                formatShortDate(context, range.start),
                formatShortDate(context, range.end),
                proposals.coveredPeriods,
              ),
              style: muted,
            ),
            if (proposals.showsSizing) ...[
              const SizedBox(height: Space.xs),
              Text(
                importSizedFromText(context, proposals.sizing, today: today),
                style: muted,
              ),
            ],
            if (proposals.deferredCard case final total?) ...[
              const SizedBox(height: Space.m),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(Space.m),
                  child: Text(l10n.importDeferredCard(money(context, total))),
                ),
              ),
            ],
            if (nothing) ...[
              const SizedBox(height: Space.l),
              Text(l10n.importNothingToChange),
            ],
            if (review.guesses.isNotEmpty) ...[
              heading(l10n.importGuesses),
              for (final group in review.guessGroups)
                payeeTile(
                  group,
                  trailing: TextButton(
                    onPressed: () => _review.value = review.confirmGroup(group),
                    child: Text(l10n.importLooksRight),
                  ),
                ),
            ],
            if (review.toCheck.isNotEmpty) ...[
              heading(l10n.importToCheck),
              for (final group in review.toCheckGroups) payeeTile(group),
              ToCheckActions(
                review: _review,
                miscId: snapshot.defaultEnvelope.id,
                miscName: snapshot.defaultEnvelope.name,
              ),
            ],
            if (envelopes.isNotEmpty) ...[
              heading(l10n.navEnvelopes),
              for (final proposal in envelopes)
                _EnvelopeProposalTile(
                  proposal: proposal,
                  name: _envelopeName(proposal.envelopeId, snapshot),
                  snapshot: snapshot,
                  ticked: _choices.envelopeTicked(proposal),
                  // An envelope the import creates has no checkbox (spec
                  // 0017, R7).
                  onTick:
                      proposal.proposed == null ||
                          isNewImportEnvelope(proposal.envelopeId)
                      ? null
                      : () => setState(
                          () => _choices = _choices.toggleEnvelope(proposal),
                        ),
                  onOpen: () => _openBreakdown(proposal, snapshot),
                ),
            ],
            if (recurring.isNotEmpty) ...[
              heading(l10n.importRecurringTitle),
              // Counted once (spec 0017, R11).
              Text(l10n.importRecurringPartOfEnvelope, style: muted),
              const SizedBox(height: Space.s),
              for (final proposal in recurring)
                switch (proposal) {
                  NewPriceProposal() => CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _choices.recurringTicked(proposal),
                    onChanged: (_) => setState(
                      () => _choices = _choices.toggleRecurring(proposal),
                    ),
                    title: Text(proposal.rule.name),
                    subtitle: Text(
                      l10n.importNewPriceFrom(
                        money(context, proposal.oldPrice),
                        money(context, proposal.newPrice),
                        formatShortDate(context, proposal.from),
                      ),
                    ),
                  ),
                  NewRecurringProposal(:final candidate) => ImportRecurringTile(
                    candidate: candidate,
                    ticked: _choices.recurringTicked(proposal),
                    onTick: () => setState(
                      () => _choices = _choices.toggleRecurring(proposal),
                    ),
                    lines: [
                      ...newRecurringLines(
                        context,
                        candidate,
                        envelopeIcon: importEnvelopeIcon(
                          snapshot,
                          candidate.envelopeId,
                        ),
                      ),
                      importRecurringEnvelopeLine(
                        l10n,
                        candidate,
                        envelopeName: candidate.envelopeId == null
                            ? null
                            : _envelopeName(candidate.envelopeId!, snapshot),
                        misc: snapshot.defaultEnvelope.name,
                      ),
                    ],
                    onOpen: () => _openRecurring(candidate, snapshot),
                  ),
                },
            ],
            if (incomes.isNotEmpty) ...[
              heading(l10n.importIncomesTitle),
              for (final proposal in incomes)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _choices.incomeTicked(proposal),
                  onChanged: (_) => setState(
                    () => _choices = _choices.toggleIncome(proposal),
                  ),
                  title: Text(switch (proposal) {
                    IncomeAmountProposal(:final income) => income.label,
                    _ => proposal.salary.payee,
                  }),
                  subtitle: Text(switch (proposal) {
                    IncomeAmountProposal() => l10n.importProposedChange(
                      money(context, proposal.oldAmount),
                      money(context, proposal.newAmount),
                    ),
                    NewIncomeProposal(:final salary) => l10n.importSalaryLine(
                      salary.payee,
                      money(context, salary.amount),
                      formatDayOfMonth(context, salary.payDay),
                    ),
                  }),
                ),
            ],
            if (ignorable.isNotEmpty || review.notCounted.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(
                  '${l10n.importIgnored} '
                  '(${review.ignored.length + review.notCounted.length})',
                ),
                children: [
                  // "Ignore the rest", one row per payee (spec 0016, R4).
                  for (final group in review.notCountedGroups)
                    payeeTile(group, reason: l10n.importReasonNotCounted),
                  for (final index in ignorable)
                    _IgnoredTile(review: _review, index: index),
                ],
              ),
            if (_files.notRead > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.m),
                child: Text(l10n.importNotRead(_files.notRead), style: muted),
              ),
            const SizedBox(height: Space.l),
          ],
        ),
      ),
    );
  }
}

class _EnvelopeIcon extends StatelessWidget {
  const _EnvelopeIcon({required this.id, required this.snapshot});

  final String id;
  final BudgetSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final envelope = snapshot.envelope(id);
    return EnvelopeAvatar(
      icon: envelope?.icon ?? newImportEnvelopes[id],
      color: envelope?.color,
    );
  }
}

class _EnvelopeProposalTile extends StatelessWidget {
  const _EnvelopeProposalTile({
    required this.proposal,
    required this.name,
    required this.snapshot,
    required this.ticked,
    required this.onTick,
    required this.onOpen,
  });

  final EnvelopeProposal proposal;
  final String name;
  final BudgetSnapshot snapshot;
  final bool ticked;
  final VoidCallback? onTick;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final proposed = proposal.proposed;
    final current = proposal.current;
    final created = isNewImportEnvelope(proposal.envelopeId);
    final lines = [
      if (created) l10n.importCreateEnvelope(name),
      // Created at 0: all its lines left out, or used only by a recurring
      // payment (spec 0017, R7).
      if (created && proposal.noLineCounted)
        '${money(context, Money.zero(proposal.basis.total.currency))} · '
            '${l10n.importNoLineCounted}'
      else if (created && proposed == null)
        money(context, Money.zero(proposal.basis.total.currency))
      // All its lines left out: its allocation stays (spec 0016, R25).
      else if (proposed == null && proposal.noLineCounted && current != null)
        '${money(context, current)} · ${l10n.importNoLineCounted}'
      else if (proposed == null)
        money(context, proposal.basis.total)
      else if (current != null)
        l10n.importProposedChange(
          money(context, current),
          money(context, proposed),
        )
      else
        money(context, proposed),
      if (proposal.basis.estimatedFromDays case final days?)
        l10n.importEstimated(days),
    ];
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // An envelope the import creates has none (spec 0017, R7).
          if (!created)
            Checkbox(
              value: ticked && onTick != null,
              onChanged: (_) => onTick?.call(),
            ),
          _EnvelopeIcon(id: proposal.envelopeId, snapshot: snapshot),
        ],
      ),
      title: Text(name),
      subtitle: Text(lines.join('\n')),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onOpen,
    );
  }
}

class _IgnoredTile extends StatelessWidget {
  const _IgnoredTile({required this.review, required this.index});

  final ValueNotifier<ImportReview> review;
  final int index;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final entry = review.value.entries[index];
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      value: !entry.ignored,
      onChanged: (on) =>
          review.value = review.value.setIgnored(index, ignored: on != true),
      title: Text(entry.payee),
      subtitle: Text(
        entry.kind == ImportLineKind.cardTotal
            ? l10n.importReasonCardTotal
            : l10n.importReasonTransfer,
      ),
      secondary: Text(money(context, entry.line.amount.abs())),
    );
  }
}

/// A line of the import: the bank's label as written, the envelope tiles,
/// "Always for", "Leave out of the calculation" (R19, R23, R31).
class ImportLineSheet extends StatefulWidget {
  const ImportLineSheet({
    required this.review,
    required this.index,
    required this.envelopes,
    required this.currency,
    super.key,
  });

  final ValueNotifier<ImportReview> review;
  final int index;
  final ImportSheetEnvelopes envelopes;
  final Currency currency;

  @override
  State<ImportLineSheet> createState() => _LineSheetState();
}

class _LineSheetState extends State<ImportLineSheet> {
  var _always = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ValueListenableBuilder(
      valueListenable: widget.review,
      builder: (context, review, _) {
        final entry = review.entries[widget.index];
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            0,
            Space.screen,
            Space.l,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(entry.payee, style: theme.textTheme.titleLarge),
              const SizedBox(height: Space.xs),
              Text(
                '${formatLongDate(context, entry.line.date)} · '
                '${money(context, entry.line.amount)}',
              ),
              const SizedBox(height: Space.m),
              Text(l10n.importBankLabel, style: theme.textTheme.labelMedium),
              SelectableText(
                entry.line.label,
                style: theme.textTheme.bodySmall,
              ),
              if (entry.isPlaceable) ...[
                const SizedBox(height: Space.m),
                ImportEnvelopeTiles(
                  envelopes: widget.envelopes,
                  selected: entry.envelopeId,
                  onSelected: (id) => widget.review.value = review.move(
                    widget.index,
                    id,
                    always: _always,
                  ),
                ),
                if (entry.payeeKey.isNotEmpty)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _always,
                    onChanged: (value) => setState(() => _always = value),
                    title: Text(l10n.importAlwaysFor(entry.payee)),
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: entry.leftOut,
                  onChanged: (value) => widget.review.value = review.leaveOut(
                    widget.index,
                    leftOut: value,
                  ),
                  title: Text(l10n.importLeaveOut),
                ),
                if (entry.guess && entry.envelopeId != null)
                  FilledButton.tonal(
                    onPressed: () {
                      widget.review.value = review.confirm(widget.index);
                      Navigator.pop(context);
                    },
                    child: Text(l10n.importLooksRight),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// What to do with the lines left to check before applying (spec 0009,
/// R32; spec 0016, R5).
enum ToCheckChoice { place, ignore, misc }

/// "{count} lines without an envelope": place them, ignore them, or put
/// them in Misc (spec 0016, R5). Closing the dialog places them.
Future<ToCheckChoice> askToCheckLeft(
  BuildContext context, {
  required int count,
  required String misc,
}) async {
  final l10n = AppLocalizations.of(context);
  return await showDialog<ToCheckChoice>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.importToCheckLeftTitle(count)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, ToCheckChoice.place),
              child: Text(l10n.importPlaceThem),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, ToCheckChoice.ignore),
              child: Text(l10n.importIgnoreThem),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, ToCheckChoice.misc),
              child: Text(l10n.importPutInMisc(misc)),
            ),
          ],
        ),
      ) ??
      ToCheckChoice.place;
}

/// Under the To check rows: "Put the rest in Misc" (spec 0010, R7) and
/// "Ignore the rest", which acts at once and offers Undo in a snackbar
/// (spec 0016, R1, R3).
class ToCheckActions extends StatelessWidget {
  const ToCheckActions({
    required this.review,
    required this.miscId,
    required this.miscName,
    super.key,
  });

  final ValueNotifier<ImportReview> review;
  final String miscId;
  final String miscName;

  void _ignoreRest(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final indexes = review.value.toCheck;
    review.value = review.value.ignoreRest();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.importIgnoredCount(indexes.length)),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => review.value = review.value.countAgain(indexes),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Wrap(
        spacing: Space.s,
        children: [
          TextButton(
            onPressed: () => review.value = review.value.putToCheckIn(miscId),
            child: Text(l10n.importPutRestInMisc(miscName)),
          ),
          TextButton(
            onPressed: () => _ignoreRest(context),
            child: Text(l10n.importIgnoreRest),
          ),
        ],
      ),
    );
  }
}

/// The lines under a new recurring payment (spec 0009, R27): its amount
/// and when, every month or every year (spec 0016, R32), then a hint:
/// "Looks yearly", or, found from one line, "Looks like a subscription"
/// when it will be one and "Seen once in the files" otherwise (spec 0016,
/// R9). [envelopeIcon] is the icon of the envelope it goes to.
List<String> newRecurringLines(
  BuildContext context,
  RecurringCandidate candidate, {
  required String? envelopeIcon,
}) {
  final l10n = AppLocalizations.of(context);
  final amount = money(context, candidate.amount);
  return [
    if (candidate.yearly) ...[
      l10n.importRecurringYearly(
        amount,
        formatShortDate(context, candidate.latest.line.date),
      ),
      l10n.importLooksYearly,
    ] else
      l10n.importRecurringMonthly(
        amount,
        formatDayOfMonth(context, candidate.dayOfMonth),
      ),
    if (candidate.foundFromOneLine)
      candidate.isSubscriptionIn(envelopeIcon)
          ? l10n.importRecurringOneLine
          : l10n.importRecurringSeenOnce,
  ];
}

/// "Envelopes are worked out from November; …" (spec 0010, R3).
String importSizedFromText(
  BuildContext context,
  SizingPeriod sizing, {
  required CalendarDate today,
}) {
  final l10n = AppLocalizations.of(context);
  return switch (sizing.period) {
    final period? => l10n.importSizedFrom(
      formatPeriodTitle(context, period, today: today, capitalized: false),
    ),
    null => l10n.importSizedFromDays(sizing.days),
  };
}

/// A payee of Guesses to check or To check (spec 0010, R5): its envelope's
/// icon (a question mark when it has none), the payee, the number of lines
/// and their total, and for a guess its envelope.
class ImportPayeeTile extends StatelessWidget {
  const ImportPayeeTile({
    required this.group,
    required this.envelopeName,
    required this.envelopeIcon,
    required this.onTap,
    this.envelopeColor,
    this.reason,
    this.trailing,
    super.key,
  });

  final PayeeGroup group;
  final String? envelopeName;
  final String? envelopeIcon;
  final int? envelopeColor;
  final VoidCallback onTap;

  /// Why it is in the Ignored group (spec 0016, R4).
  final String? reason;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: envelopeName == null
          ? const CircleAvatar(child: Icon(Icons.help_outline_rounded))
          : EnvelopeAvatar(icon: envelopeIcon, color: envelopeColor),
      title: Text(group.payee),
      subtitle: Text(
        [
          l10n.importPayeeRow(group.count, money(context, group.total)),
          // A credit gives money back: "−17.50 € · Refund" (spec 0016,
          // R29).
          if (group.total.isNegative) l10n.refund,
          ?envelopeName,
          ?reason,
        ].join(' · '),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }
}

/// A payee's lines in the sizing period (spec 0010, R6): the bank's label
/// of the latest as written, the lines, the envelope tiles, "Always for",
/// "Leave out of the calculation", and "Looks right" for a guess. An
/// envelope chosen places every line.
///
/// Opened from a Recurring row ([wholePayee]), an envelope chosen places
/// every line of the payee in the files, older ones too, so that the
/// recurring payment follows, with or without "Always for" (spec 0017,
/// R10).
class ImportPayeeSheet extends StatefulWidget {
  const ImportPayeeSheet({
    required this.review,
    required this.indexes,
    required this.envelopes,
    this.wholePayee = false,
    super.key,
  });

  final ValueNotifier<ImportReview> review;

  /// The lines of the payee, newest first.
  final List<int> indexes;
  final ImportSheetEnvelopes envelopes;
  final bool wholePayee;

  @override
  State<ImportPayeeSheet> createState() => _PayeeSheetState();
}

class _PayeeSheetState extends State<ImportPayeeSheet> {
  var _always = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ValueListenableBuilder(
      valueListenable: widget.review,
      builder: (context, review, _) {
        final indexes = widget.indexes;
        final entries = [for (final i in indexes) review.entries[i]];
        final latest = entries.first;
        final envelopeId =
            entries.every((e) => e.envelopeId == latest.envelopeId)
            ? latest.envelopeId
            : null;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            0,
            Space.screen,
            Space.l,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(latest.payee, style: theme.textTheme.titleLarge),
              const SizedBox(height: Space.m),
              Text(l10n.importBankLabel, style: theme.textTheme.labelMedium),
              SelectableText(
                latest.line.label,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: Space.s),
              for (final entry in entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.xs),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(formatLongDate(context, entry.line.date)),
                      ),
                      Text(money(context, entry.line.amount)),
                    ],
                  ),
                ),
              const SizedBox(height: Space.m),
              ImportEnvelopeTiles(
                envelopes: widget.envelopes,
                selected: envelopeId,
                onSelected: (id) => widget.review.value = widget.wholePayee
                    ? review.placePayee(latest.payeeKey, id, always: _always)
                    : review.placeLines(indexes, id, always: _always),
              ),
              if (latest.payeeKey.isNotEmpty)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _always,
                  onChanged: (value) => setState(() => _always = value),
                  title: Text(l10n.importAlwaysFor(latest.payee)),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: entries.every((e) => e.leftOut),
                onChanged: (value) => widget.review.value = review
                    .leaveOutLines(indexes, leftOut: value),
                title: Text(l10n.importLeaveOut),
              ),
              if (envelopeId != null && entries.any((e) => e.guess))
                FilledButton.tonal(
                  onPressed: () {
                    widget.review.value = review.placeLines(
                      indexes,
                      envelopeId,
                    );
                    Navigator.pop(context);
                  },
                  child: Text(l10n.importLooksRight),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// The envelope tiles of the import's sheets (spec 0017, R1, R2): the
/// envelopes used, then, under "No amount", the others.
class ImportEnvelopeTiles extends StatelessWidget {
  const ImportEnvelopeTiles({
    required this.envelopes,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final ImportSheetEnvelopes envelopes;
  final String? selected;
  final ValueChanged<String> onSelected;

  Widget _tiles(List<Envelope> envelopes) => Wrap(
    spacing: Space.s,
    runSpacing: Space.s,
    children: [
      for (final envelope in envelopes)
        ChoiceChip(
          avatar: Icon(envelopeIcon(envelope.icon)),
          label: Text(envelope.name),
          selected: selected == envelope.id,
          onSelected: (_) => onSelected(envelope.id),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tiles(envelopes.used),
        if (envelopes.notUsed.isNotEmpty) ...[
          const SizedBox(height: Space.m),
          Semantics(header: true, child: Eyebrow(l10n.envelopesNoAmount)),
          const SizedBox(height: Space.s),
          _tiles(envelopes.notUsed),
        ],
      ],
    );
  }
}

/// The envelope line of a new recurring payment (spec 0017, R10): "In
/// Insurance", or "Envelope to choose · in Misc for now" when it waits in
/// [misc] for the person's choice.
String importRecurringEnvelopeLine(
  AppLocalizations l10n,
  RecurringCandidate candidate, {
  required String? envelopeName,
  required String misc,
}) => candidate.envelopeToChoose || envelopeName == null
    ? l10n.importRecurringToChoose(misc)
    : l10n.importRecurringIn(envelopeName);

/// A new recurring payment of the review, or of step 4 of the quick start
/// (spec 0009, R27; spec 0017, R10, R14): the checkbox ticks or unticks
/// it, the rest of the row opens its payee's sheet. [lines] go under its
/// name: amount, hint, envelope.
class ImportRecurringTile extends StatelessWidget {
  const ImportRecurringTile({
    required this.candidate,
    required this.ticked,
    required this.onTick,
    required this.lines,
    required this.onOpen,
    super.key,
  });

  final RecurringCandidate candidate;
  final bool ticked;
  final VoidCallback onTick;
  final List<String> lines;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Semantics(
      label: candidate.payee,
      child: Checkbox(value: ticked, onChanged: (_) => onTick()),
    ),
    title: Text(candidate.payee),
    subtitle: Text(lines.join('\n')),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: onOpen,
  );
}

/// How an envelope's proposed amount is worked out (R23).
class _BreakdownSheet extends StatelessWidget {
  const _BreakdownSheet({
    required this.review,
    required this.envelopeId,
    required this.icon,
    required this.proposalOf,
    required this.name,
    required this.onOpenLine,
  });

  final ValueNotifier<ImportReview> review;
  final String envelopeId;

  /// The envelope's icon: Gifts says why its lines are left out.
  final String? icon;
  final EnvelopeProposal? Function(ImportReview review) proposalOf;
  final String name;
  final void Function(int index) onOpenLine;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ValueListenableBuilder(
      valueListenable: review,
      builder: (context, current, _) {
        final proposal = proposalOf(current);
        // Lines of this envelope in the sizing period (spec 0010, R2),
        // left out ones included, newest first.
        final indexes =
            [
              for (final (i, e) in current.entries.indexed)
                if (e.envelopeId == envelopeId &&
                    e.isPlaceable &&
                    current.inSizing(i))
                  i,
            ]..sort(
              (a, b) => current.entries[b].line.date.compareTo(
                current.entries[a].line.date,
              ),
            );
        final counted = proposal?.basis.entries.toSet() ?? const {};
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            0,
            Space.screen,
            Space.l,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(name, style: theme.textTheme.titleLarge),
              const SizedBox(height: Space.s),
              if (icon == giftsIcon) ...[
                Text(l10n.importGiftsLeftOut),
                const SizedBox(height: Space.s),
              ],
              for (final index in indexes)
                Builder(
                  builder: (context) {
                    final entry = current.entries[index];
                    final inRange = counted.contains(entry) || entry.leftOut;
                    return CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: !entry.leftOut,
                      onChanged: inRange
                          ? (on) => review.value = current.leaveOut(
                              index,
                              leftOut: on != true,
                            )
                          : null,
                      title: Text(entry.payee),
                      subtitle: Text(
                        [
                          formatShortDate(context, entry.line.date),
                          if (entry.kind == ImportLineKind.refund) l10n.refund,
                          // Left out of the monthly amount (spec 0016, R33).
                          if (entry.looksYearly) l10n.importLooksYearly,
                        ].join(' · '),
                      ),
                      secondary: TextButton(
                        onPressed: () => onOpenLine(index),
                        child: Text(money(context, entry.spending)),
                      ),
                    );
                  },
                ),
              if (proposal != null) ...[
                const Divider(),
                Text(
                  _result(context, l10n, proposal),
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// "200.15 € in 1 period → 210 €", or the estimate (R21, R23).
String _result(
  BuildContext context,
  AppLocalizations l10n,
  EnvelopeProposal proposal,
) {
  final total = money(context, proposal.basis.total);
  final amount = proposal.proposed == null
      ? '–'
      : money(context, proposal.proposed!);
  final days = proposal.basis.estimatedFromDays;
  if (days != null) return '$total · ${l10n.importEstimated(days)} → $amount';
  return l10n.importBreakdownResult(total, proposal.basis.periods, amount);
}

/// After applying: what changed, with Undo (R33).
class ImportSummaryScreen extends ConsumerStatefulWidget {
  const ImportSummaryScreen({required this.result, super.key});

  final ImportResult result;

  @override
  ConsumerState<ImportSummaryScreen> createState() =>
      _ImportSummaryScreenState();
}

class _ImportSummaryScreenState extends ConsumerState<ImportSummaryScreen> {
  var _busy = false;

  Future<void> _undo() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    await ref.read(repositoryProvider).undoImport(widget.result.undo);
    if (!mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(l10n.importUndone)));
    context.go(Routes.dataBackup);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final r = widget.result;
    final lines = [
      if (r.allocationsChanged > 0)
        l10n.importDoneAllocations(r.allocationsChanged),
      if (r.recurringAdded + r.pricesChanged > 0)
        l10n.importDoneRecurring(r.recurringAdded + r.pricesChanged),
      if (r.incomesAdded + r.incomesUpdated > 0)
        l10n.importDoneIncomes(r.incomesAdded + r.incomesUpdated),
    ];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.dataBackup);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.importSourceBank),
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(Space.screen),
            children: [
              Icon(
                Icons.check_circle_rounded,
                size: 48,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: Space.m),
              for (final line in lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.s),
                  child: Text(line, style: theme.textTheme.titleMedium),
                ),
              if (lines.isEmpty) Text(l10n.importNothingToChange),
              const SizedBox(height: Space.l),
              FilledButton(
                onPressed: _busy ? null : () => context.go(Routes.dataBackup),
                child: Text(l10n.done),
              ),
              const SizedBox(height: Space.s),
              OutlinedButton(
                onPressed: _busy ? null : _undo,
                child: Text(l10n.undo),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
