import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../formatting/date_format.dart';
import '../../theme/tokens.dart';
import '../../widgets/round_icon_button.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/money.dart';
import 'recurring_form.dart';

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

/// Subscriptions and other recurring payments, with what they cost per
/// month and per year.
class RecurringScreen extends ConsumerWidget {
  const RecurringScreen({super.key});

  static List<EnvelopeOption> envelopeOptions(
    BudgetSnapshot snapshot,
    BudgetPeriod period,
  ) => [
    for (final envelope in [
      ...snapshot.data.envelopes,
    ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)))
      if (envelope.isVisibleIn(period))
        EnvelopeOption(
          key: envelope.id,
          name: envelope.name,
          icon: envelope.icon,
          color: envelope.color,
        ),
  ];

  static Future<void> edit(
    BuildContext context,
    WidgetRef ref, {
    RecurringRule? existing,
  }) async {
    final snapshot = ref.read(snapshotProvider).value!;
    final period = snapshot.periodOf(ref.read(todayProvider));
    final result = await showRecurringForm(
      context,
      currency: snapshot.currency,
      envelopes: envelopeOptions(snapshot, period),
      periodStart: period.start,
      existing: existing,
      existingEnvelopeKey: existing?.envelopeId,
    );
    if (result == null) return;
    await ref
        .read(repositoryProvider)
        .saveRecurringRule(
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
          ),
        );
    await ref
        .read(repositoryProvider)
        .postDueOccurrences(today: ref.read(todayProvider));
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    RecurringRule rule,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteRecurringTitle(rule.name)),
        content: Text(l10n.deleteRecurringBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(repositoryProvider).deleteRecurringRule(rule.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    if (snapshot == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final today = ref.watch(todayProvider);
    final envelopes = {for (final e in snapshot.data.envelopes) e.id: e};
    final horizon = today.addMonths(13);
    final rules =
        [
          for (final rule in snapshot.data.recurringRules)
            (
              rule: rule,
              next: rule.occurrencesBetween(today, horizon).firstOrNull,
            ),
        ]..sort((a, b) {
          final aDate = a.next?.dueDate, bDate = b.next?.dueDate;
          if (aDate == null || bDate == null) {
            return aDate == null ? (bDate == null ? 0 : 1) : -1;
          }
          return aDate.compareTo(bDate);
        });
    final active = rules.where((r) => r.next != null).toList();

    // Cost of the next 12 months at current prices, and its monthly average.
    final yearly = Money.sum([
      for (final r in active)
        for (final o in r.rule.occurrencesBetween(
          today,
          today.addMonths(12).addDays(-1),
        ))
          o.amount,
    ], snapshot.currency);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navRecurring),
        actions: [
          RoundIconButton(
            icon: Icons.add_rounded,
            tooltip: l10n.newRecurring,
            onPressed: () => edit(context, ref),
          ),
          const SizedBox(width: Space.s),
        ],
      ),
      body: rules.isEmpty
          ? EmptyState(
              icon: Icons.autorenew_rounded,
              title: l10n.recurringEmptyTitle,
              body: l10n.recurringEmptyBody,
              actionLabel: l10n.newRecurring,
              actionIcon: Icons.add_rounded,
              onAction: () => edit(context, ref),
            )
          : ListView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom + Space.xl,
              ),
              children: [
                Card(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: _Stat(
                            label: l10n.perMonthAverage,
                            value: money(context, yearly.divideTruncated(12)),
                          ),
                        ),
                        Expanded(
                          child: _Stat(
                            label: l10n.perYear,
                            value: money(context, yearly),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                for (final (:rule, :next) in rules)
                  ListTile(
                    leading: envelopes[rule.envelopeId] == null
                        ? const EnvelopeAvatar(icon: null, color: null)
                        : EnvelopeAvatar.of(envelopes[rule.envelopeId]!),
                    title: Text(rule.name),
                    subtitle: Text(
                      [
                        recurringSchedule(context, rule),
                        if (next != null)
                          l10n.nextOn(formatShortDate(context, next.dueDate))
                        else
                          l10n.ended,
                      ].join(' · '),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          next == null ? '' : money(context, next.amount),
                          style: theme.textTheme.titleMedium,
                        ),
                        PopupMenuButton<String>(
                          onSelected: (_) => _delete(context, ref, rule),
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(l10n.delete),
                            ),
                          ],
                        ),
                      ],
                    ),
                    onTap: () => edit(context, ref, existing: rule),
                  ),
              ],
            ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        // One line, shrunk if needed, rather than a number cut in two
        // (spec 0002, R22).
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(value, style: theme.textTheme.titleLarge, maxLines: 1),
        ),
      ],
    );
  }
}
