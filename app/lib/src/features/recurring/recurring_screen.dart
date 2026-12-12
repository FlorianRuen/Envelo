import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../formatting/date_format.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/eyebrow.dart';
import '../../widgets/fitted_label.dart';
import '../../widgets/fold_header.dart';
import '../../widgets/money.dart';
import '../../widgets/round_icon_button.dart';
import '../../widgets/small_tile.dart';
import 'recurring_editor.dart';

/// "Every month on the 5th", "Every year on March 3".
String recurringSchedule(BuildContext context, RecurringRule rule) {
  final l10n = AppLocalizations.of(context);
  return rule.frequency == RecurrenceFrequency.monthly
      ? l10n.everyMonthOn(formatDayOfMonth(context, rule.dayOfMonth))
      : l10n.everyYearOn(
          rule.dayOfMonth,
          formatMonth(context, rule.monthOfYear!),
        );
}

/// A recurring payment as Recurring shows it: its payment of the current
/// period, or its next one, or none when it has ended.
typedef _Payment = ({RecurringRule rule, RecurringOccurrence? occurrence});

/// Subscriptions and other recurring payments (spec 0008, R20 to R24): what
/// they cost per month and over 12 months, then the payments of this
/// period, the later ones and, folded, the ended ones.
class RecurringScreen extends ConsumerStatefulWidget {
  const RecurringScreen({super.key});

  /// Opens the recurring payment editor (R25), for a new payment or
  /// [existing], and saves what it returns.
  static Future<void> edit(
    BuildContext context,
    WidgetRef ref, {
    RecurringRule? existing,
  }) async {
    final snapshot = ref.read(snapshotProvider).value!;
    final today = ref.read(todayProvider);
    final period = snapshot.periodOf(today);
    final summary = BudgetEngine.summarize(snapshot.data, period, today: today);
    final envelopes =
        snapshot.data.envelopes.where((e) => e.isVisibleIn(period)).toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    // An archived envelope the payment still goes to comes last, chosen.
    final current = existing == null
        ? null
        : snapshot.envelope(existing.envelopeId);
    if (current != null && !envelopes.contains(current)) {
      envelopes.add(current);
    }
    final repository = ref.read(repositoryProvider);
    final result = await showRecurringEditor(
      context,
      currency: snapshot.currency,
      envelopes: envelopes,
      summaries: {for (final s in summary.envelopes) s.envelope.id: s},
      periodStart: period.start,
      existing: existing,
      onDelete: existing == null
          ? null
          : () => repository.deleteRecurringRule(existing.id),
    );
    if (result == null) return;
    await repository.saveRecurringRule(
      RecurringRuleDraft(
        id: existing?.id,
        name: result.name,
        envelopeId: result.envelopeKey,
        frequency: result.frequency,
        dayOfMonth: result.dayOfMonth,
        monthOfYear: result.monthOfYear,
        startDate: result.startDate,
        endDate: result.endDate,
        pricingMode: result.pricingMode,
        prices: result.prices,
        // Kept as they are until the editor shows them (spec 0011).
        isSubscription: existing?.isSubscription ?? false,
        commitmentEnd: existing?.commitmentEnd,
        renewalMonths: existing?.renewalMonths,
      ),
    );
    await repository.postDueOccurrences(today: ref.read(todayProvider));
  }

  @override
  ConsumerState<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends ConsumerState<RecurringScreen> {
  bool _endedOpen = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    if (snapshot == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final today = ref.watch(todayProvider);
    final period = snapshot.periodOf(today);
    final rules = snapshot.data.recurringRules;
    final envelopes = {for (final e in snapshot.data.envelopes) e.id: e};
    final posted = {for (final t in snapshot.data.transactions) t.id};

    final thisPeriod = <_Payment>[];
    final later = <_Payment>[];
    final ended = <RecurringRule>[];
    for (final rule in rules) {
      final due = rule.occurrencesBetween(period.start, period.end).firstOrNull;
      if (due != null) {
        thisPeriod.add((rule: rule, occurrence: due));
        continue;
      }
      final after = period.end.addDays(1);
      final from = rule.startDate > after ? rule.startDate : after;
      final next = rule
          .occurrencesBetween(from, from.addMonths(13))
          .firstOrNull;
      if (next != null) {
        later.add((rule: rule, occurrence: next));
      } else {
        ended.add(rule);
      }
    }
    int byDate(_Payment a, _Payment b) =>
        a.occurrence!.dueDate.compareTo(b.occurrence!.dueDate);
    thisPeriod.sort(byDate);
    later.sort(byDate);
    // The most recently ended first.
    ended.sort(
      (a, b) => (b.endDate ?? b.startDate).compareTo(a.endDate ?? a.startDate),
    );

    // Cost of the next 12 months at current prices, and its monthly average
    // (R21, as before).
    final yearly = Money.sum([
      for (final rule in rules)
        for (final o in rule.occurrencesBetween(
          today,
          today.addMonths(12).addDays(-1),
        ))
          o.amount,
    ], snapshot.currency);
    final bottom = MediaQuery.paddingOf(context).bottom;

    Widget group(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(Space.xs, Space.xl, 0, Space.m - 2),
      child: Semantics(header: true, child: Eyebrow(title)),
    );

    Widget card(List<Widget> rows) => Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.row),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.s),
        child: Column(children: rows),
      ),
    );

    Widget row(_Payment payment, {required bool inPeriod}) => _PaymentRow(
      rule: payment.rule,
      envelope: envelopes[payment.rule.envelopeId],
      occurrence: payment.occurrence,
      paid: inPeriod && posted.contains(payment.occurrence!.transactionId),
    );

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.screen,
        Space.m,
        Space.screen,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: FittedLabel(
                l10n.navRecurring,
                style: theme.textTheme.headlineMedium,
                alignment: AlignmentDirectional.centerStart,
              ),
            ),
          ),
          const SizedBox(width: Space.s),
          RoundIconButton(
            icon: Icons.add_rounded,
            tooltip: l10n.newRecurring,
            onPressed: () => RecurringScreen.edit(context, ref),
          ),
        ],
      ),
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: rules.isEmpty
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  Expanded(
                    child: EmptyState(
                      icon: Icons.autorenew_rounded,
                      title: l10n.recurringEmptyTitle,
                      body: l10n.recurringEmptyBody,
                      actionLabel: l10n.newRecurring,
                      actionIcon: Icons.add_rounded,
                      onAction: () => RecurringScreen.edit(context, ref),
                    ),
                  ),
                ],
              )
            : ListView(
                padding: EdgeInsets.only(bottom: bottom + Space.xl),
                children: [
                  header,
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.screen,
                      Space.l,
                      Space.screen,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: SmallTile(
                                  label: l10n.perMonthAverage,
                                  amount: yearly.divideTruncated(12),
                                ),
                              ),
                              const SizedBox(width: Space.m),
                              Expanded(
                                child: SmallTile(
                                  label: l10n.perYear,
                                  amount: yearly,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (thisPeriod.isNotEmpty) ...[
                          group(l10n.recurringThisPeriod),
                          card([
                            for (final p in thisPeriod) row(p, inPeriod: true),
                          ]),
                        ],
                        if (later.isNotEmpty) ...[
                          group(l10n.recurringLater),
                          card([
                            for (final p in later) row(p, inPeriod: false),
                          ]),
                        ],
                        if (ended.isNotEmpty) ...[
                          const SizedBox(height: Space.m),
                          FoldHeader(
                            title: l10n.recurringEnded,
                            open: _endedOpen,
                            onTap: () =>
                                setState(() => _endedOpen = !_endedOpen),
                          ),
                          if (_endedOpen)
                            card([
                              for (final rule in ended)
                                _PaymentRow(
                                  rule: rule,
                                  envelope: envelopes[rule.envelopeId],
                                  occurrence: null,
                                  paid: false,
                                ),
                            ]),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// A recurring payment (R22): its envelope's icon, its name, "Every month
/// on the 5th · Video streaming", and on the right its amount with its due
/// date, "Paid · Dec 5" once taken, or "Ended". Tapping it opens its
/// editor (R23).
class _PaymentRow extends ConsumerWidget {
  const _PaymentRow({
    required this.rule,
    required this.envelope,
    required this.occurrence,
    required this.paid,
  });

  final RecurringRule rule;
  final Envelope? envelope;

  /// Its payment of the period or its next one; `null` once ended.
  final RecurringOccurrence? occurrence;
  final bool paid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final onTrack = theme.extension<BudgetColors>()!.onTrack;
    final schedule = recurringSchedule(context, rule);
    final occurrence = this.occurrence;
    final small = theme.textTheme.labelMedium?.copyWith(
      color: muted,
      fontWeight: FontWeight.w600,
    );

    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    Widget fitted(Widget child) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: large
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      child: child,
    );

    final List<Widget> end;
    if (occurrence == null) {
      end = [fitted(Text(l10n.recurringEndedRow, style: small))];
    } else {
      final date = formatShortDate(context, occurrence.dueDate);
      end = [
        fitted(
          Text(
            money(context, occurrence.amount),
            maxLines: 1,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        fitted(
          paid
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_rounded, size: 14, color: onTrack),
                    const SizedBox(width: Space.xs),
                    Text(
                      l10n.recurringPaid(date),
                      style: small?.copyWith(color: onTrack),
                    ),
                  ],
                )
              : Text(date, style: small),
        ),
      ];
    }

    return InkWell(
      onTap: () => RecurringScreen.edit(context, ref, existing: rule),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.m + 2,
          vertical: Space.s + 2,
        ),
        child: Row(
          children: [
            envelope == null
                ? const EnvelopeAvatar(
                    icon: null,
                    color: null,
                    size: 42,
                    square: true,
                  )
                : EnvelopeAvatar.of(envelope!, size: 42, square: true),
            const SizedBox(width: Space.m),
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
                    envelope == null
                        ? schedule
                        : l10n.recurringWithEnvelope(schedule, envelope!.name),
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                  // At a very large text size, the amount goes under the
                  // text rather than leaving it too narrow for one word.
                  if (large)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: end,
                    ),
                ],
              ),
            ),
            if (!large) ...[
              const SizedBox(width: Space.s),
              // At most a third of the row, shrunk to fit.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width / 3,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: end,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
