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

/// "Every month on the 5th", "Every year on March 3". For an instalment
/// plan, what is left to pay after [today] (spec 0018, R18, R19), "2
/// payments left · 200.00 €" or "Paid off"; once it has ended, or with no
/// [today], its number of payments and total, "4 payments · 400.00 €"
/// (R10).
String recurringSchedule(
  BuildContext context,
  RecurringRule rule, {
  CalendarDate? today,
}) {
  final l10n = AppLocalizations.of(context);
  if (InstalmentPlan.of(rule) case final plan?) {
    if (today == null || plan.lastPayment < today) {
      return l10n.instalmentsPlan(plan.count, money(context, plan.total));
    }
    final left = plan.leftAfter(today);
    return left.paidOff
        ? l10n.instalmentsPaidOff
        : l10n.instalmentsLeft(left.count, money(context, left.total));
  }
  return rule.frequency == RecurrenceFrequency.monthly
      ? l10n.everyMonthOn(formatDayOfMonth(context, rule.dayOfMonth))
      : l10n.everyYearOn(
          rule.dayOfMonth,
          formatMonth(context, rule.monthOfYear!),
        );
}

/// Recurring payments (spec 0008, R20 to R24; spec 0018, R7 to R10): what
/// they cost per month and over 12 months, then DIRECT DEBITS,
/// SUBSCRIPTIONS and IN INSTALMENTS, each with its summary, and, folded,
/// the ended ones.
class RecurringScreen extends ConsumerStatefulWidget {
  const RecurringScreen({this.subscriptions = false, super.key});

  /// Opens scrolled to SUBSCRIPTIONS, as a subscription reminder does
  /// (spec 0018, R9).
  final bool subscriptions;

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
      today: today,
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
        kind: result.kind,
        commitmentEnd: result.commitmentEnd,
        renewalMonths: result.renewalMonths,
      ),
    );
    await repository.postDueOccurrences(today: ref.read(todayProvider));
  }

  @override
  ConsumerState<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends ConsumerState<RecurringScreen> {
  bool _endedOpen = false;

  /// The SUBSCRIPTIONS eyebrow, scrolled to when [RecurringScreen.
  /// subscriptions] is set (R9).
  final _subscriptionsKey = GlobalKey();
  late bool _scrollToSubscriptions = widget.subscriptions;

  @override
  void didUpdateWidget(RecurringScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.subscriptions && !oldWidget.subscriptions) {
      _scrollToSubscriptions = true;
    }
  }

  /// Once the groups are laid out, brings SUBSCRIPTIONS to the top.
  void _scheduleScroll() {
    if (!_scrollToSubscriptions) return;
    _scrollToSubscriptions = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final group = _subscriptionsKey.currentContext;
      if (group == null || !group.mounted) return;
      Scrollable.ensureVisible(group, duration: Duration.zero);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    if (snapshot == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final today = ref.watch(todayProvider);
    final rules = snapshot.data.recurringRules;
    final bottom = MediaQuery.paddingOf(context).bottom;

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

    if (rules.isEmpty) {
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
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
          ),
        ),
      );
    }

    _scheduleScroll();
    final envelopes = {for (final e in snapshot.data.envelopes) e.id: e};
    // Every group is built at once, so that SUBSCRIPTIONS can be scrolled
    // to (R9).
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: bottom + Space.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                  children: _groups(context, snapshot, today, envelopes),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The tiles, the three groups and ENDED (spec 0018, R7).
  List<Widget> _groups(
    BuildContext context,
    BudgetSnapshot snapshot,
    CalendarDate today,
    Map<String, Envelope> envelopes,
  ) {
    final l10n = AppLocalizations.of(context);
    final overview = RecurringOverview.of(
      snapshot.data.recurringRules,
      period: snapshot.periodOf(today),
      today: today,
      currency: snapshot.currency,
      posted: {for (final t in snapshot.data.transactions) t.id},
    );

    Widget paymentRow(RecurringPayment payment) {
      final rule = payment.rule;
      final envelope = envelopes[rule.envelopeId];
      return _PaymentRow(
        rule: rule,
        envelope: envelope,
        occurrence: payment.occurrence,
        paid: payment.paid,
        today: today,
      );
    }

    Widget subscriptionRow(SubscriptionEntry subscription) {
      final rule = subscription.rule;
      final status = subscription.status;
      final envelope = envelopes[rule.envelopeId];
      final String state = switch (status.state) {
        SubscriptionState.committedUntil => l10n.subscriptionCommittedUntil(
          formatDateWithYear(context, status.date!),
        ),
        SubscriptionState.renewsOn => l10n.subscriptionRenewsOn(
          formatShortDate(context, status.date!),
        ),
        _ => l10n.subscriptionNoCommitment,
      };
      final price = money(context, rule.priceOn(today));
      return _PaymentRow(
        rule: rule,
        envelope: envelope,
        occurrence: null,
        paid: false,
        today: today,
        // Renews or ends within 60 days (R7).
        tag: !status.isSoon(today)
            ? null
            : status.state == SubscriptionState.renewsOn
            ? l10n.subscriptionTagRenewsSoon
            : l10n.subscriptionTagEndsSoon,
        subtitle: envelope == null
            ? state
            : l10n.recurringWithEnvelope(state, envelope.name),
        price: rule.frequency == RecurrenceFrequency.yearly
            ? l10n.subscriptionPerYear(price)
            : l10n.subscriptionPerMonth(price),
      );
    }

    return [
      _tiles(perMonth: overview.cost.perMonth, perYear: overview.cost.perYear),
      if (overview.directDebits.isNotEmpty) ...[
        _group(
          l10n.recurringGroupDirectDebits,
          l10n.recurringGroupPerMonth(
            money(context, overview.directDebitsCost.perMonth),
          ),
        ),
        _card([for (final p in overview.directDebits) paymentRow(p)]),
      ],
      if (overview.subscriptions.isNotEmpty) ...[
        _group(
          l10n.recurringSubscriptions,
          l10n.recurringGroupPerMonthPerYear(
            money(context, overview.subscriptionsCost.perMonth),
            money(context, overview.subscriptionsCost.perYear),
          ),
          key: _subscriptionsKey,
        ),
        _card([for (final s in overview.subscriptions) subscriptionRow(s)]),
      ],
      if (overview.instalments.isNotEmpty) ...[
        _group(
          l10n.recurringGroupInstalments,
          l10n.recurringGroupLeftToPay(money(context, overview.leftToPay)),
        ),
        _card([for (final p in overview.instalments) paymentRow(p)]),
      ],
      ..._endedGroup(context, overview.ended, envelopes, today),
    ];
  }

  Widget _tiles({required Money perMonth, required Money perYear}) =>
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SmallTile(
                label: AppLocalizations.of(context).perMonthAverage,
                amount: perMonth,
              ),
            ),
            const SizedBox(width: Space.m),
            Expanded(
              child: SmallTile(
                label: AppLocalizations.of(context).perYear,
                amount: perYear,
              ),
            ),
          ],
        ),
      );

  /// A group's eyebrow and, under it, its summary, which wraps at a large
  /// text size.
  Widget _group(String title, String summary, {Key? key}) {
    final theme = Theme.of(context);
    return Padding(
      key: key,
      padding: const EdgeInsets.fromLTRB(Space.xs, Space.xl, 0, Space.m - 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Eyebrow(title)),
          const SizedBox(height: Space.xs),
          Text(
            summary,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(List<Widget> rows) => Card(
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.row),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.s),
      child: Column(children: rows),
    ),
  );

  /// ENDED, folded (spec 0008, R22), every kind.
  List<Widget> _endedGroup(
    BuildContext context,
    List<RecurringRule> ended,
    Map<String, Envelope> envelopes,
    CalendarDate today,
  ) => [
    if (ended.isNotEmpty) ...[
      const SizedBox(height: Space.m),
      FoldHeader(
        title: AppLocalizations.of(context).recurringEnded,
        open: _endedOpen,
        onTap: () => setState(() => _endedOpen = !_endedOpen),
      ),
      if (_endedOpen)
        _card([
          for (final rule in ended)
            _PaymentRow(
              rule: rule,
              envelope: envelopes[rule.envelopeId],
              occurrence: null,
              paid: false,
              today: today,
            ),
        ]),
    ],
  ];
}

/// A recurring payment (R22): its envelope's icon, its name, "Every month
/// on the 5th · Video streaming", and on the right its amount with its due
/// date, "Paid · Dec 5" once taken, or "Ended". Tapping it opens its
/// editor (R23). An instalment plan shows what is left instead of its
/// schedule, "2 payments left · 200.00 € · Misc" (spec 0018, R7, R10).
///
/// A subscription (spec 0018, R7) has [subtitle], its state, "Renews on 15
/// Mar · Internet & phone", [price], "29.99 € / month", and within 60 days
/// [tag], "Renews soon" or "Ends soon", after its name.
class _PaymentRow extends ConsumerWidget {
  const _PaymentRow({
    required this.rule,
    required this.envelope,
    required this.occurrence,
    required this.paid,
    required this.today,
    this.tag,
    this.subtitle,
    this.price,
  });

  final RecurringRule rule;
  final Envelope? envelope;

  /// Its payment of the period or its next one; `null` once ended, or for
  /// a subscription.
  final RecurringOccurrence? occurrence;
  final bool paid;
  final CalendarDate today;
  final String? tag;
  final String? subtitle;
  final String? price;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final onTrack = theme.extension<BudgetColors>()!.onTrack;
    final schedule = recurringSchedule(context, rule, today: today);
    final occurrence = this.occurrence;
    final small = theme.textTheme.labelMedium?.copyWith(
      color: muted,
      fontWeight: FontWeight.w600,
    );
    final amountStyle = theme.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w800,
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
    if (price != null) {
      end = [fitted(Text(price!, maxLines: 1, style: amountStyle))];
    } else if (occurrence == null) {
      end = [fitted(Text(l10n.recurringEndedRow, style: small))];
    } else {
      final date = formatShortDate(context, occurrence.dueDate);
      end = [
        fitted(
          Text(
            money(context, occurrence.amount),
            maxLines: 1,
            style: amountStyle,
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

    final name = Text(
      rule.name,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    );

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
                  if (tag != null)
                    Wrap(
                      spacing: Space.s,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [name, _Tag(tag!)],
                    )
                  else
                    name,
                  Text(
                    subtitle ??
                        (envelope == null
                            ? schedule
                            : l10n.recurringWithEnvelope(
                                schedule,
                                envelope!.name,
                              )),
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

/// The small "Renews soon" or "Ends soon" tag after a name (spec 0018, R7).
class _Tag extends StatelessWidget {
  const _Tag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.primaryContainer,
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: 2),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: colors.onPrimaryContainer,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
