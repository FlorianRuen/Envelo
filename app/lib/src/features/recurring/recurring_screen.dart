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
import '../../widgets/row_card.dart';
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
/// period, the later ones and, folded, the ended ones. A capsule switches
/// to the subscriptions only, grouped by commitment (spec 0011, R6).
class RecurringScreen extends ConsumerStatefulWidget {
  const RecurringScreen({this.subscriptions = false, super.key});

  /// Opens on the Subscriptions view, as a subscription reminder does
  /// (spec 0012, R10).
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
        kind: result.isSubscription
            ? RecurringKind.subscription
            : RecurringKind.directDebit,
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

  /// The Subscriptions view rather than All (spec 0011, R6).
  late bool _subscriptions = widget.subscriptions;

  @override
  void didUpdateWidget(RecurringScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.subscriptions != oldWidget.subscriptions) {
      _subscriptions = widget.subscriptions;
    }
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

    // All · Subscriptions (R6), under the title.
    final capsule = Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.screen,
        Space.m,
        Space.screen,
        0,
      ),
      child: SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: false, label: FittedLabel(l10n.recurringAll)),
          ButtonSegment(
            value: true,
            label: FittedLabel(l10n.recurringSubscriptions),
          ),
        ],
        selected: {_subscriptions},
        onSelectionChanged: (s) => setState(() => _subscriptions = s.single),
      ),
    );

    final envelopes = {for (final e in snapshot.data.envelopes) e.id: e};
    final content = _subscriptions
        ? _subscriptionsView(context, snapshot, today, envelopes)
        : _allView(context, snapshot, today, envelopes);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.only(bottom: bottom + Space.xl),
          children: [
            header,
            capsule,
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.screen,
                Space.l,
                Space.screen,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: content,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Every recurring payment (spec 0008, R21, R22): the tiles, then THIS
  /// PERIOD, LATER and, folded, ENDED.
  List<Widget> _allView(
    BuildContext context,
    BudgetSnapshot snapshot,
    CalendarDate today,
    Map<String, Envelope> envelopes,
  ) {
    final l10n = AppLocalizations.of(context);
    final period = snapshot.periodOf(today);
    final rules = snapshot.data.recurringRules;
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
    _sortEnded(ended);

    // Cost of the next 12 months at current prices, and its monthly average
    // (R21, as before).
    final cost = RecurringCost.of(
      rules,
      today: today,
      currency: snapshot.currency,
    );

    // A subscription that ends or renews soon is tagged (spec 0011, R8).
    bool tagged(RecurringRule rule) =>
        rule.isSubscription && rule.subscriptionStatus(today).isSoon(today);

    Widget row(_Payment payment, {required bool inPeriod}) => _PaymentRow(
      rule: payment.rule,
      envelope: envelopes[payment.rule.envelopeId],
      occurrence: payment.occurrence,
      paid: inPeriod && posted.contains(payment.occurrence!.transactionId),
      tagged: tagged(payment.rule),
    );

    return [
      _tiles(
        perMonth: cost.perMonth,
        perYearLabel: l10n.perYear,
        perYear: cost.perYear,
      ),
      if (thisPeriod.isNotEmpty) ...[
        _group(l10n.recurringThisPeriod),
        _card([for (final p in thisPeriod) row(p, inPeriod: true)]),
      ],
      if (later.isNotEmpty) ...[
        _group(l10n.recurringLater),
        _card([for (final p in later) row(p, inPeriod: false)]),
      ],
      ..._endedGroup(context, ended, envelopes),
    ];
  }

  /// The subscriptions only (spec 0011, R6, R7): what they cost per month
  /// and per year, then RENEWS SOON, COMMITTED, NO COMMITMENT and, folded,
  /// ENDED.
  List<Widget> _subscriptionsView(
    BuildContext context,
    BudgetSnapshot snapshot,
    CalendarDate today,
    Map<String, Envelope> envelopes,
  ) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final subscriptions = snapshot.data.recurringRules
        .where((rule) => rule.isSubscription)
        .toList();
    if (subscriptions.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.l,
            vertical: Space.xxl,
          ),
          child: Column(
            children: [
              const IconDisc(Icons.subscriptions_rounded),
              const SizedBox(height: Space.m),
              Text(
                l10n.subscriptionsEmpty,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ];
    }

    final soon = <_Subscription>[];
    final committed = <_Subscription>[];
    final free = <_Subscription>[];
    final ended = <RecurringRule>[];
    for (final rule in subscriptions) {
      final status = rule.subscriptionStatus(today);
      final subscription = (rule: rule, status: status);
      if (status.state == SubscriptionState.ended) {
        ended.add(rule);
      } else if (status.isSoon(today)) {
        soon.add(subscription);
      } else if (status.state == SubscriptionState.committedUntil) {
        committed.add(subscription);
      } else {
        free.add(subscription);
      }
    }
    int byDate(_Subscription a, _Subscription b) =>
        a.status.date!.compareTo(b.status.date!);
    soon.sort(byDate);
    committed.sort(byDate);
    // By price, highest first: a yearly one counts for a twelfth.
    int monthly(RecurringRule rule) {
      final price = rule.priceOn(today).minor;
      return rule.frequency == RecurrenceFrequency.yearly ? price ~/ 12 : price;
    }

    free.sort((a, b) => monthly(b.rule).compareTo(monthly(a.rule)));
    _sortEnded(ended);

    final cost = RecurringCost.of(
      subscriptions,
      today: today,
      currency: snapshot.currency,
    );

    Widget row(_Subscription subscription) {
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
        subtitle: envelope == null
            ? state
            : l10n.recurringWithEnvelope(state, envelope.name),
        price: rule.frequency == RecurrenceFrequency.yearly
            ? l10n.subscriptionPerYear(price)
            : l10n.subscriptionPerMonth(price),
      );
    }

    return [
      _tiles(
        perMonth: cost.perMonth,
        perYearLabel: l10n.subscriptionsPerYear,
        perYear: cost.perYear,
      ),
      if (soon.isNotEmpty) ...[
        _group(l10n.subscriptionsRenewsSoon),
        _card([for (final s in soon) row(s)]),
      ],
      if (committed.isNotEmpty) ...[
        _group(l10n.subscriptionsCommitted),
        _card([for (final s in committed) row(s)]),
      ],
      if (free.isNotEmpty) ...[
        _group(l10n.subscriptionsNoCommitment),
        _card([for (final s in free) row(s)]),
      ],
      ..._endedGroup(context, ended, envelopes),
    ];
  }

  /// The most recently ended first.
  static void _sortEnded(List<RecurringRule> ended) => ended.sort(
    (a, b) => (b.endDate ?? b.startDate).compareTo(a.endDate ?? a.startDate),
  );

  Widget _tiles({
    required Money perMonth,
    required String perYearLabel,
    required Money perYear,
  }) => IntrinsicHeight(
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
          child: SmallTile(label: perYearLabel, amount: perYear),
        ),
      ],
    ),
  );

  Widget _group(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.xs, Space.xl, 0, Space.m - 2),
    child: Semantics(header: true, child: Eyebrow(title)),
  );

  Widget _card(List<Widget> rows) => Card(
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.row),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.s),
      child: Column(children: rows),
    ),
  );

  /// ENDED, folded (spec 0008, R22).
  List<Widget> _endedGroup(
    BuildContext context,
    List<RecurringRule> ended,
    Map<String, Envelope> envelopes,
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
            ),
        ]),
    ],
  ];
}

/// A subscription as the Subscriptions view shows it: its rule and its
/// state today (spec 0011, R4).
typedef _Subscription = ({RecurringRule rule, SubscriptionStatus status});

/// A recurring payment (R22): its envelope's icon, its name, "Every month
/// on the 5th · Video streaming", and on the right its amount with its due
/// date, "Paid · Dec 5" once taken, or "Ended". Tapping it opens its
/// editor (R23).
///
/// In Subscriptions (spec 0011, R6), [subtitle] gives its state, "Renews on
/// 15 Mar · Internet & phone", and [price] its price, "29.99 € / month". In
/// All, [tagged] adds "Subscription" after its name (R8).
class _PaymentRow extends ConsumerWidget {
  const _PaymentRow({
    required this.rule,
    required this.envelope,
    required this.occurrence,
    required this.paid,
    this.tagged = false,
    this.subtitle,
    this.price,
  });

  final RecurringRule rule;
  final Envelope? envelope;

  /// Its payment of the period or its next one; `null` once ended, or in
  /// Subscriptions.
  final RecurringOccurrence? occurrence;
  final bool paid;
  final bool tagged;
  final String? subtitle;
  final String? price;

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
                  if (tagged)
                    Wrap(
                      spacing: Space.s,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [name, _Tag(l10n.subscriptionTag)],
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

/// The small "Subscription" tag after a name (spec 0011, R8).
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
