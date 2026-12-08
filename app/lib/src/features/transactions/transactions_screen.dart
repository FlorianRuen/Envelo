import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../formatting/date_format.dart';
import '../../routing/router.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/round_icon_button.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/money.dart';
import '../../widgets/period_switcher.dart';
import 'transaction_editor.dart';

/// Transactions of the displayed period, newest first, grouped by day.
class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({this.envelopeId, super.key});

  /// Shows only this envelope's transactions.
  final String? envelopeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    final period = ref.watch(selectedPeriodProvider);
    if (snapshot == null || period == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final envelopes = {for (final e in snapshot.data.envelopes) e.id: e};
    final filter = envelopes[envelopeId];
    final transactions =
        snapshot.data.transactions
            .where(
              (t) =>
                  period.contains(t.date) &&
                  (filter == null || t.envelopeId == filter.id),
            )
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));

    final byDay = <CalendarDate, List<Transaction>>{};
    for (final transaction in transactions) {
      (byDay[transaction.date] ??= []).add(transaction);
    }

    return Scaffold(
      appBar: AppBar(
        title: const PeriodSwitcher(),
        centerTitle: true,
        actions: [
          RoundIconButton(
            icon: Icons.add_rounded,
            tooltip: l10n.addTransaction,
            onPressed: () =>
                showTransactionEditor(context, envelopeId: filter?.id),
          ),
          const SizedBox(width: Space.s),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _EnvelopeFilter(
              envelopes: snapshot.data.envelopes,
              selected: filter,
            ),
          ),
        ),
      ),
      body: transactions.isEmpty
          ? EmptyState(
              icon: Icons.receipt_long_rounded,
              title: l10n.transactionsEmptyTitle,
              body: l10n.transactionsEmptyBody,
              actionLabel: l10n.addExpense,
              actionIcon: Icons.add_rounded,
              onAction: () =>
                  showTransactionEditor(context, envelopeId: filter?.id),
            )
          : ListView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom + Space.xl,
              ),
              children: [
                for (final MapEntry(key: day, value: items)
                    in byDay.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: Text(
                      formatLongDate(context, day),
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  for (final transaction in items)
                    _TransactionTile(
                      transaction: transaction,
                      envelope: envelopes[transaction.envelopeId],
                    ),
                ],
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
    final sorted = [...envelopes]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          FilterChip(
            label: Text(l10n.allEnvelopes),
            selected: selected == null,
            onSelected: (_) => _select(context, null),
          ),
          for (final envelope in sorted) ...[
            const SizedBox(width: 8),
            FilterChip(
              avatar: Icon(
                envelopeIcon(envelope.icon),
                color: envelopeColor(context, envelope.color),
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
        leading: envelope == null
            ? const EnvelopeAvatar(icon: null, color: null)
            : EnvelopeAvatar.of(envelope!),
        title: Text(description ?? envelopeName),
        subtitle: Row(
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
        ),
        trailing: Text(
          refund
              ? '+${money(context, transaction.amount)}'
              : money(context, -transaction.amount),
          style: theme.textTheme.titleMedium?.copyWith(
            color: refund ? theme.extension<BudgetColors>()!.onTrack : null,
          ),
        ),
        onTap: () => showTransactionEditor(context, existing: transaction),
      ),
    );
  }
}
