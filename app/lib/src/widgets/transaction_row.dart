import 'package:envelo_core/envelo_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../data/providers.dart';
import '../formatting/date_format.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'envelope_visuals.dart';
import 'eyebrow.dart';
import 'money.dart';

/// A day of transactions (spec 0004, R27): its date in capitals, a fine
/// line, and what was spent that day. On Transactions and on an envelope's
/// screen (spec 0008, R13).
class DayHeader extends StatelessWidget {
  const DayHeader({required this.date, required this.items, super.key});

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

/// A transaction in a day's card (spec 0004, R27): icon square, label,
/// envelope (with the recurring icon for an automatic one), amount. A swipe
/// deletes it, with "Undo". A payment of an instalment plan shows which one
/// it is after its envelope, "Misc · 2/4" or "Misc · Last instalment"
/// (spec 0018, R17).
///
/// With [onEnvelopeTap], the icon square opens the envelope's screen (spec
/// 0008, R10).
class TransactionRow extends ConsumerWidget {
  const TransactionRow({
    required this.transaction,
    required this.envelope,
    required this.onTap,
    this.onEnvelopeTap,
    super.key,
  });

  final Transaction transaction;
  final Envelope? envelope;
  final VoidCallback onTap;
  final VoidCallback? onEnvelopeTap;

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
    // Found from its id, so it stays right when its amount or date is
    // edited; gone with its plan (R17, R22).
    final instalment = switch (transaction.recurringRuleId) {
      final ruleId? =>
        ref
            .watch(snapshotProvider)
            .value
            ?.data
            .recurringRules
            .where((rule) => rule.id == ruleId)
            .map(InstalmentPlan.of)
            .firstOrNull
            ?.numberOf(transaction.id),
      null => null,
    };
    final envelopeText = description == null
        ? (refund ? l10n.refund : l10n.expense)
        : envelopeName;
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
          child: instalment == null
              ? Text(envelopeText, overflow: TextOverflow.ellipsis)
              : Text(
                  l10n.recurringWithEnvelope(
                    envelopeText,
                    instalment.isLast
                        ? l10n.instalmentLast
                        : l10n.instalmentNumber(
                            instalment.number,
                            instalment.count,
                          ),
                  ),
                  // "Instalment 2 of 4" rather than "2 slash 4".
                  semanticsLabel: instalment.isLast
                      ? null
                      : '$envelopeText, ${l10n.instalmentNumberSemantics(instalment.number, instalment.count)}',
                  overflow: TextOverflow.ellipsis,
                ),
        ),
      ],
    );
    final Widget avatar = envelope == null
        ? const EnvelopeAvatar(icon: null, color: null, square: true)
        : EnvelopeAvatar.of(envelope!, size: 42, square: true);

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
        leading: onEnvelopeTap == null || envelope == null
            ? avatar
            : Semantics(
                button: true,
                label: envelopeName,
                excludeSemantics: true,
                child: InkWell(
                  onTap: onEnvelopeTap,
                  borderRadius: BorderRadius.circular(14),
                  child: avatar,
                ),
              ),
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
        onTap: onTap,
      ),
    );
  }
}
