import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../formatting/date_format.dart';
import '../../routing/router.dart';
import '../../theme/tokens.dart';
import '../../widgets/budget_progress_bar.dart';
import '../../widgets/envelope_status.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/eyebrow.dart';
import '../../widgets/fitted_label.dart';
import '../../widgets/hero_amount.dart';
import '../../widgets/money.dart';
import '../../widgets/period_capsule.dart';
import '../../widgets/pill.dart';
import '../../widgets/round_icon_button.dart';
import '../../widgets/transaction_row.dart';
import '../recurring/recurring_screen.dart';
import '../transactions/transaction_editor.dart';
import 'envelope_editor.dart';

/// One envelope (spec 0008, R10 to R14): what is left in the period, what
/// was spent of its allocation, its recurring payments and its
/// transactions, with "Edit" and "+".
///
/// It follows the period of Home and Transactions. An archived envelope is
/// read-only (R9a): it opens on its last period, cannot go past it, and has
/// no "Edit" or "+".
class EnvelopeScreen extends ConsumerStatefulWidget {
  const EnvelopeScreen({required this.envelopeId, super.key});

  final String envelopeId;

  @override
  ConsumerState<EnvelopeScreen> createState() => _EnvelopeScreenState();
}

class _EnvelopeScreenState extends ConsumerState<EnvelopeScreen> {
  /// The period shown for an archived envelope; its last one when `null`.
  CalendarDate? _archivedPeriodStart;

  void _back() =>
      context.canPop() ? context.pop() : context.go(Routes.envelopes);

  Future<void> _edit(BudgetSnapshot snapshot, Envelope envelope) async {
    final today = ref.read(todayProvider);
    final current = BudgetEngine.summarize(
      snapshot.data,
      snapshot.periodOf(today),
      today: today,
    );
    final allocation = current.envelopes
        .where((e) => e.envelope.id == envelope.id)
        .firstOrNull
        ?.allocated;
    final result = await showEnvelopeEditor(
      context,
      existing: envelope,
      allocation: allocation,
    );
    // Archived: its screen goes too, back to the list.
    if (result == EnvelopeEditorResult.archived && mounted) _back();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    final selected = ref.watch(selectedPeriodProvider);
    if (snapshot == null || selected == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final today = ref.watch(todayProvider);
    final envelope = snapshot.envelope(widget.envelopeId);
    final back = RoundIconButton(
      icon: Icons.arrow_back_rounded,
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: _back,
    );
    if (envelope == null) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.s,
              Space.screen,
              0,
            ),
            child: Align(alignment: AlignmentDirectional.topStart, child: back),
          ),
        ),
      );
    }

    final rule = snapshot.periodRule;
    final current = snapshot.periodOf(today);
    final archivedOn = envelope.archivedOn;
    final archived = !envelope.isVisibleIn(current);

    final BudgetPeriod period;
    final VoidCallback onPrevious;
    final VoidCallback? onNext;
    final VoidCallback? backToToday;
    if (archived) {
      // Its last period is the one before its archive date.
      final last = snapshot.periodOf(archivedOn!.addDays(-1));
      final start = _archivedPeriodStart;
      period = start == null || start > last.start
          ? last
          : snapshot.periodOf(start);
      onPrevious = () =>
          setState(() => _archivedPeriodStart = rule.previous(period).start);
      onNext = period == last
          ? null
          : () =>
                setState(() => _archivedPeriodStart = rule.next(period).start);
      backToToday = null;
    } else {
      final controller = ref.read(selectedPeriodStartProvider.notifier);
      period = selected;
      onPrevious = () =>
          controller.show(rule.previous(period), current: current);
      onNext = () => controller.show(rule.next(period), current: current);
      backToToday = period == current ? null : controller.showCurrent;
    }

    final summary = BudgetEngine.summarize(snapshot.data, period, today: today);
    final zero = Money.zero(snapshot.currency);
    final item =
        summary.envelopes
            .where((e) => e.envelope.id == envelope.id)
            .firstOrNull ??
        EnvelopeSummary(
          envelope: envelope,
          allocated: zero,
          spent: zero,
          upcoming: zero,
        );
    final recurring = [
      for (final rule in snapshot.data.recurringRules)
        if (rule.envelopeId == envelope.id &&
            (rule.endDate == null || rule.endDate! >= today))
          rule,
    ];
    final transactions =
        snapshot.data.transactions
            .where(
              (t) => t.envelopeId == envelope.id && period.contains(t.date),
            )
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    final byDay = <CalendarDate, List<Transaction>>{};
    for (final transaction in transactions) {
      (byDay[transaction.date] ??= []).add(transaction);
    }

    Widget group(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(Space.xs, Space.xl, 0, Space.m - 2),
      child: Semantics(header: true, child: Eyebrow(title)),
    );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.s,
            Space.screen,
            Space.xl,
          ),
          children: [
            Row(
              children: [
                back,
                const Spacer(),
                if (!archived) ...[
                  Pill(
                    label: l10n.edit,
                    icon: Icons.edit_rounded,
                    onTap: () => _edit(snapshot, envelope),
                  ),
                  const SizedBox(width: Space.s),
                  RoundIconButton(
                    icon: Icons.add_rounded,
                    tooltip: l10n.addTransaction,
                    onPressed: () =>
                        showTransactionEditor(context, envelopeId: envelope.id),
                  ),
                ],
              ],
            ),
            const SizedBox(height: Space.m),
            Row(
              children: [
                EnvelopeAvatar.of(envelope, size: 48, square: true),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          envelope.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (archived)
                        Text(
                          l10n.archivedOnDate(
                            formatShortDate(context, archivedOn!),
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.l),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedLabel(
                        formatPeriodTitle(context, period, today: today),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                        alignment: AlignmentDirectional.centerStart,
                      ),
                      if (backToToday != null)
                        Pill(
                          label: l10n.backToToday,
                          icon: Icons.undo_rounded,
                          onTap: backToToday,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.s),
                PeriodCapsule(onPrevious: onPrevious, onNext: onNext),
              ],
            ),
            const SizedBox(height: Space.m),
            _LeftTile(summary: item),
            if (recurring.isNotEmpty) ...[
              group(l10n.envelopeRecurring),
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.row),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.s),
                  child: Column(
                    children: [
                      for (final rule in recurring)
                        _RecurringRow(rule: rule, today: today),
                    ],
                  ),
                ),
              ),
            ],
            group(l10n.envelopeThisPeriod),
            if (transactions.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.xs,
                  vertical: Space.s,
                ),
                child: Text(
                  l10n.envelopeNothingSpent,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (final MapEntry(key: date, value: items)
                  in byDay.entries) ...[
                DayHeader(date: date, items: items),
                Card(
                  child: Column(
                    children: [
                      for (final transaction in items)
                        TransactionRow(
                          transaction: transaction,
                          envelope: envelope,
                          onTap: () => showTransactionEditor(
                            context,
                            existing: transaction,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
          ],
        ),
      ),
    );
  }
}

/// LEFT, the hero amount in the status colour, the status when not on
/// track, a bar, and what is spent (and upcoming) of the allocation (R11).
class _LeftTile extends StatelessWidget {
  const _LeftTile({required this.summary});

  final EnvelopeSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final status = summary.status;
    final color = statusColor(context, status);
    final spent = money(context, summary.spent);
    final allocated = money(context, summary.allocated);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Eyebrow(l10n.envelopeLeft)),
                if (status != EnvelopeStatus.onTrack) ...[
                  const SizedBox(width: Space.s),
                  // At the end, on one line, shrunk at a large text size.
                  Flexible(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Pill(
                          label: statusLabel(context, status),
                          icon: statusIcon(status),
                          color: color,
                          dense: true,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: Space.s),
            HeroAmount(amount: summary.available, size: 48, color: color),
            const SizedBox(height: Space.l),
            BudgetProgressBar(summary: summary),
            const SizedBox(height: 10),
            Text(
              summary.upcoming.isZero
                  ? l10n.envelopeSpentOf(spent, allocated)
                  : l10n.envelopeSpentUpcomingOf(
                      spent,
                      money(context, summary.upcoming),
                      allocated,
                    ),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A recurring payment of the envelope (R12): name, "Every month on the
/// 5th", the amount of its next payment. Opens its editor.
class _RecurringRow extends ConsumerWidget {
  const _RecurringRow({required this.rule, required this.today});

  final RecurringRule rule;
  final CalendarDate today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final next = rule
        .occurrencesBetween(today, today.addMonths(13))
        .firstOrNull;
    final amount = next?.amount ?? rule.priceOn(today);
    return InkWell(
      onTap: () => RecurringScreen.edit(context, ref, existing: rule),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.l,
          vertical: Space.s + 2,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rule.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    recurringSchedule(context, rule),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.s),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width / 3,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  money(context, amount),
                  maxLines: 1,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
