import 'package:envelo_core/envelo_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../formatting/date_format.dart';
import '../../routing/router.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/eyebrow.dart';
import '../../widgets/fitted_label.dart';
import '../../widgets/money.dart';
import '../../widgets/period_switcher.dart';
import '../../widgets/round_icon_button.dart';
import 'transaction_editor.dart';

/// Transactions of the displayed period, newest first, grouped by day
/// (spec 0004, R24 to R28): a summary, a search, a strip of the period's
/// days, envelope filters, and each day in a card with its total.
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({this.envelopeId, super.key});

  /// Shows only this envelope's transactions.
  final String? envelopeId;

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _search = TextEditingController();
  bool _searching = false;

  /// The day tapped in the strip: only its transactions show (R25).
  CalendarDate? _day;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggleSearch() => setState(() {
    _searching = !_searching;
    if (!_searching) _search.clear();
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    final period = ref.watch(selectedPeriodProvider);
    if (snapshot == null || period == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final today = ref.watch(todayProvider);
    final envelopes = {for (final e in snapshot.data.envelopes) e.id: e};
    final filter = envelopes[widget.envelopeId];
    final day = _day != null && period.contains(_day!) ? _day : null;

    final inPeriod =
        snapshot.data.transactions
            .where((t) => period.contains(t.date))
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    final query = _search.text.trim().toLowerCase();
    bool matches(Transaction t) {
      if (query.isEmpty) return true;
      final note = t.description?.toLowerCase() ?? '';
      final envelope = envelopes[t.envelopeId]?.name.toLowerCase() ?? '';
      return note.contains(query) || envelope.contains(query);
    }

    final shown = [
      for (final t in inPeriod)
        if ((filter == null || t.envelopeId == filter.id) &&
            (day == null || t.date == day) &&
            matches(t))
          t,
    ];
    final byDay = <CalendarDate, List<Transaction>>{};
    for (final transaction in shown) {
      (byDay[transaction.date] ??= []).add(transaction);
    }
    final spent = Money.sum(inPeriod.map((t) => t.spending), snapshot.currency);
    final bottom = MediaQuery.paddingOf(context).bottom;

    final Widget list;
    if (inPeriod.isEmpty) {
      list = EmptyState(
        icon: Icons.receipt_long_rounded,
        title: l10n.transactionsEmptyTitle,
        body: l10n.transactionsEmptyBody,
        actionLabel: l10n.addExpense,
        actionIcon: Icons.add_rounded,
        onAction: () => showTransactionEditor(context, envelopeId: filter?.id),
      );
    } else if (shown.isEmpty) {
      list = Padding(
        padding: const EdgeInsets.all(Space.xl),
        child: Text(
          l10n.searchNoMatch,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    } else {
      list = ListView(
        padding: EdgeInsets.fromLTRB(
          Space.screen,
          0,
          Space.screen,
          bottom + Space.xl,
        ),
        children: [
          for (final MapEntry(key: date, value: items) in byDay.entries) ...[
            _DayHeader(date: date, items: items),
            Card(
              child: Column(
                children: [
                  for (final transaction in items)
                    _TransactionTile(
                      transaction: transaction,
                      envelope: envelopes[transaction.envelopeId],
                    ),
                ],
              ),
            ),
          ],
        ],
      );
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: FittedLabel(
                            l10n.navTransactions,
                            style: theme.textTheme.headlineMedium,
                            alignment: AlignmentDirectional.centerStart,
                          ),
                        ),
                        Text(
                          l10n.transactionsSummary(
                            inPeriod.length,
                            money(context, spent),
                            _periodName(context, period, today),
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  RoundIconButton(
                    icon: _searching
                        ? Icons.search_off_rounded
                        : Icons.search_rounded,
                    tooltip: l10n.search,
                    onPressed: _toggleSearch,
                  ),
                  const SizedBox(width: Space.s),
                  RoundIconButton(
                    icon: Icons.add_rounded,
                    tooltip: l10n.addTransaction,
                    onPressed: () =>
                        showTransactionEditor(context, envelopeId: filter?.id),
                  ),
                ],
              ),
            ),
            if (_searching)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.screen,
                  Space.m,
                  Space.screen,
                  0,
                ),
                child: TextField(
                  controller: _search,
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: l10n.searchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    fillColor: theme.colorScheme.surfaceContainerLow,
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(
                        Radius.circular(Radii.row),
                      ),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.screen,
                Space.m,
                Space.screen,
                Space.m,
              ),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: Space.m),
                  child: Column(
                    children: [
                      const PeriodSwitcher(),
                      _DayStrip(
                        key: ValueKey(period.start),
                        period: period,
                        today: today,
                        selected: day,
                        withTransactions: {for (final t in inPeriod) t.date},
                        onTap: (tapped) => setState(
                          () => _day = tapped == day ? null : tapped,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _EnvelopeFilter(
              envelopes: snapshot.data.envelopes,
              selected: filter,
            ),
            const SizedBox(height: Space.xs),
            Expanded(child: list),
          ],
        ),
      ),
    );
  }
}

/// "December" for a period that is a calendar month, its dates otherwise.
String _periodName(
  BuildContext context,
  BudgetPeriod period,
  CalendarDate today,
) {
  final start = period.start;
  final end = period.end;
  final isMonth =
      start.day == 1 &&
      end.year == start.year &&
      end.month == start.month &&
      end.addDays(1).day == 1;
  if (!isMonth) return formatPeriod(context, period, today: today);
  final locale = Localizations.localeOf(context).toLanguageTag();
  final date = DateTime(start.year, start.month);
  return start.year == today.year
      ? DateFormat.MMMM(locale).format(date)
      : DateFormat.yMMMM(locale).format(date);
}

/// The period's days, side by side, scrolling sideways (R25): today has a
/// ring, days with transactions a disc, the chosen day is inverted. It opens
/// on today, or on the last day of a past period.
class _DayStrip extends StatefulWidget {
  const _DayStrip({
    required this.period,
    required this.today,
    required this.selected,
    required this.withTransactions,
    required this.onTap,
    super.key,
  });

  final BudgetPeriod period;
  final CalendarDate today;
  final CalendarDate? selected;
  final Set<CalendarDate> withTransactions;
  final ValueChanged<CalendarDate> onTap;

  @override
  State<_DayStrip> createState() => _DayStripState();
}

class _DayStripState extends State<_DayStrip> {
  static const _itemWidth = 46.0;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    final period = widget.period;
    final target = period.contains(widget.today)
        ? widget.today
        : (widget.today > period.end ? period.end : period.start);
    final index = period.start.daysUntil(target);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final position = _scroll.position;
      final offset =
          index * _itemWidth - (position.viewportDimension - _itemWidth) / 2;
      _scroll.jumpTo(offset.clamp(0, position.maxScrollExtent));
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final weekday = DateFormat.E(locale);
    final period = widget.period;
    final days = [
      for (var d = period.start; d <= period.end; d = d.addDays(1)) d,
    ];
    final marked = theme.brightness == Brightness.dark
        ? colors.surfaceContainerHigh
        : colors.surfaceContainer;

    return SizedBox(
      height: 72,
      child: ListView.builder(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Space.s),
        itemCount: days.length,
        itemExtent: _itemWidth,
        itemBuilder: (context, i) {
          final day = days[i];
          final selected = day == widget.selected;
          final isToday = day == widget.today;
          final has = widget.withTransactions.contains(day);
          final date = DateTime(day.year, day.month, day.day);
          return Semantics(
            label: formatLongDate(context, day),
            button: true,
            selected: selected,
            excludeSemantics: true,
            child: InkResponse(
              onTap: () => widget.onTap(day),
              radius: 24,
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      // "L", "M" in French, "M", "T" in English.
                      weekday.format(date).substring(0, 1).toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: selected || isToday
                            ? colors.onSurface
                            : colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: Space.xs),
                    Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? colors.onSurface
                            : (has ? marked : null),
                        border: isToday && !selected
                            ? Border.all(color: colors.onSurface, width: 1.5)
                            : null,
                      ),
                      child: Text(
                        '${day.day}',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: selected ? colors.surface : colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A day: its date in capitals, a fine line, and what was spent that day
/// (R27).
class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.date, required this.items});

  final CalendarDate date;
  final List<Transaction> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = -Money.sum(
      items.map((t) => t.spending),
      items.first.amount.currency,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.xs, Space.l, Space.xs, Space.s),
      child: Row(
        children: [
          Eyebrow(formatWeekdayDay(context, date)),
          const SizedBox(width: Space.s + 2),
          Expanded(child: Divider(color: theme.colorScheme.outlineVariant)),
          const SizedBox(width: Space.s + 2),
          Text(
            total.isPositive
                ? '+${money(context, total)}'
                : money(context, total),
            style: Eyebrow.styleOf(context).copyWith(letterSpacing: 0),
          ),
        ],
      ),
    );
  }
}

class _EnvelopeFilter extends StatelessWidget {
  const _EnvelopeFilter({required this.envelopes, required this.selected});

  final List<Envelope> envelopes;
  final Envelope? selected;

  void _select(BuildContext context, String? id) => context.go(
    Uri(
      path: Routes.transactions,
      queryParameters: id == null ? null : {'envelope': id},
    ).toString(),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final sorted = [...envelopes]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: Space.screen),
      child: Row(
        children: [
          ChoiceChip(
            label: Text(l10n.allEnvelopes),
            selected: selected == null,
            onSelected: (_) => _select(context, null),
          ),
          for (final envelope in sorted) ...[
            const SizedBox(width: Space.s),
            ChoiceChip(
              avatar: Icon(
                envelopeIcon(envelope.icon),
                color: selected?.id == envelope.id
                    ? colors.surface
                    : envelopeColor(context, envelope.color),
              ),
              label: Text(envelope.name),
              selected: selected?.id == envelope.id,
              onSelected: (_) => _select(context, envelope.id),
            ),
          ],
        ],
      ),
    );
  }
}

class _TransactionTile extends ConsumerWidget {
  const _TransactionTile({required this.transaction, required this.envelope});

  final Transaction transaction;
  final Envelope? envelope;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(repositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    await repository.deleteTransaction(transaction.id);
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.transactionDeleted),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => repository.restoreTransaction(transaction.id),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final refund = transaction.kind == TransactionKind.refund;
    final envelopeName = envelope?.name ?? l10n.unknownEnvelope;
    final description = transaction.description;
    final amount = Text(
      refund
          ? '+${money(context, transaction.amount)}'
          : money(context, -transaction.amount),
      style: theme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w800,
        color: refund ? theme.extension<BudgetColors>()!.onTrack : null,
      ),
    );
    // At a very large text size, the amount goes under the label rather
    // than leaving it too narrow for one word (#60).
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final envelopeLine = Row(
      children: [
        if (transaction.recurringRuleId != null) ...[
          Icon(
            Icons.autorenew_rounded,
            size: 14,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            description == null
                ? (refund ? l10n.refund : l10n.expense)
                : envelopeName,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    return Dismissible(
      key: ValueKey(transaction.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: theme.colorScheme.errorContainer,
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Icon(
          Icons.delete_outline_rounded,
          color: theme.colorScheme.onErrorContainer,
        ),
      ),
      onDismissed: (_) => _delete(context, ref),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Space.m + 2,
          vertical: Space.xs,
        ),
        leading: envelope == null
            ? const EnvelopeAvatar(icon: null, color: null, square: true)
            : EnvelopeAvatar.of(envelope!, size: 42, square: true),
        title: Text(
          description ?? envelopeName,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: large
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [envelopeLine, amount],
              )
            : envelopeLine,
        trailing: large ? null : amount,
        onTap: () => showTransactionEditor(context, existing: transaction),
      ),
    );
  }
}
