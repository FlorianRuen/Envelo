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
import '../../widgets/envelope_card.dart';
import '../../widgets/hero_amount.dart';
import '../../widgets/money.dart';
import '../../widgets/period_switcher.dart';
import '../../widgets/section_header.dart';
import '../transactions/transaction_editor.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    final summary = ref.watch(periodSummaryProvider);
    final today = ref.watch(todayProvider);

    return Scaffold(
      appBar: AppBar(title: const PeriodSwitcher(), centerTitle: true),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showTransactionEditor(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.addExpense),
      ),
      body: snapshot == null || summary == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                _Overview(summary: summary, today: today),
                if (!summary.unallocated.isZero)
                  _UnallocatedBanner(amount: summary.unallocated),
                SectionHeader(title: l10n.navEnvelopes),
                for (final envelope in summary.envelopes)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.screen,
                      0,
                      Space.screen,
                      Space.s,
                    ),
                    child: EnvelopeCard(
                      summary: envelope,
                      onTap: () => context.go(
                        Uri(
                          path: Routes.transactions,
                          queryParameters: {'envelope': envelope.envelope.id},
                        ).toString(),
                      ),
                    ),
                  ),
                _Upcoming(
                  occurrences: BudgetEngine.upcomingOccurrences(
                    snapshot.data,
                    summary.period,
                  ),
                ),
              ],
            ),
    );
  }
}

/// What is left in all envelopes, per day, and how many days remain.
class _Overview extends StatelessWidget {
  const _Overview({required this.summary, required this.today});

  final PeriodSummary summary;
  final CalendarDate today;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final period = summary.period;
    final available = summary.available;
    final daily = summary.dailyAllowance(today);
    final colors = theme.extension<BudgetColors>()!;
    final String status;
    if (today > period.end) {
      status = l10n.periodEnded;
    } else if (today < period.start) {
      status = l10n.periodStartsOn(formatShortDate(context, period.start));
    } else {
      status = l10n.daysLeft(period.daysRemaining(today));
    }

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.availableInEnvelopes,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: Space.xs),
            HeroAmount(
              amount: available,
              color: available.isNegative
                  ? colors.overspent
                  : theme.colorScheme.onPrimaryContainer,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (daily != null)
                  Chip(
                    avatar: const Icon(Icons.today_rounded),
                    label: Text(l10n.perDay(money(context, daily))),
                  ),
                Chip(
                  avatar: const Icon(Icons.hourglass_bottom_rounded),
                  label: Text(status),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              l10n.overviewDetails(
                money(context, summary.income),
                money(context, summary.spent),
                money(context, summary.upcoming),
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Income not given to any envelope, or more allocated than earned.
class _UnallocatedBanner extends StatelessWidget {
  const _UnallocatedBanner({required this.amount});

  final Money amount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final over = amount.isNegative;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      color: over
          ? theme.colorScheme.errorContainer
          : theme.colorScheme.secondaryContainer,
      child: ListTile(
        leading: Icon(
          over ? Icons.warning_amber_rounded : Icons.lightbulb_outline_rounded,
        ),
        title: Text(
          over
              ? l10n.overAllocated(money(context, -amount))
              : l10n.leftToAllocate(money(context, amount)),
        ),
        subtitle: Text(over ? l10n.overAllocatedHint : l10n.leftToAllocateHint),
        onTap: () => context.go(Routes.envelopes),
      ),
    );
  }
}

class _Upcoming extends StatelessWidget {
  const _Upcoming({required this.occurrences});

  final List<RecurringOccurrence> occurrences;

  @override
  Widget build(BuildContext context) {
    if (occurrences.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.upcomingPayments),
        for (final occurrence in occurrences)
          ListTile(
            leading: const Icon(Icons.schedule_rounded),
            title: Text(occurrence.rule.name),
            subtitle: Text(formatLongDate(context, occurrence.dueDate)),
            trailing: Text(
              money(context, occurrence.amount),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            onTap: () => context.go(Routes.recurring),
          ),
      ],
    );
  }
}
