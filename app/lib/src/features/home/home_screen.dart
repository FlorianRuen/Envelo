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
import '../../widgets/budget_progress_bar.dart';
import '../../widgets/envelope_card.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/eyebrow.dart';
import '../../widgets/fitted_label.dart';
import '../../widgets/hero_amount.dart';
import '../../widgets/money.dart';
import '../../widgets/pill.dart';
import '../../widgets/round_icon_button.dart';
import 'finish_setup.dart';

/// Home (spec 0004, R8 to R12): the period, what is available, per day and
/// to allocate, the envelopes in a grid, the upcoming payments.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    final summary = ref.watch(periodSummaryProvider);
    final today = ref.watch(todayProvider);

    if (snapshot == null || summary == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    // The floating navigation bar's height, added by the shell.
    final bottom = MediaQuery.paddingOf(context).bottom;
    final envelopes = summary.envelopes;
    final upcoming = BudgetEngine.upcomingOccurrences(
      snapshot.data,
      summary.period,
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            Space.screen,
            Space.m,
            Space.screen,
            bottom + Space.xl,
          ),
          children: [
            _Header(period: summary.period, today: today),
            const SizedBox(height: Space.l),
            _AvailableTile(summary: summary, today: today),
            const SizedBox(height: Space.m),
            _SmallTiles(summary: summary, today: today),
            const FinishSetupCard(),
            const SizedBox(height: Space.xl),
            _SectionTitle(
              title: l10n.navEnvelopes,
              actionLabel: l10n.seeAll,
              onAction: () => context.go(Routes.envelopes),
            ),
            const SizedBox(height: Space.m),
            for (var i = 0; i < envelopes.length; i += 2)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.m),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _envelope(context, envelopes[i])),
                      const SizedBox(width: Space.m),
                      Expanded(
                        child: i + 1 < envelopes.length
                            ? _envelope(context, envelopes[i + 1])
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            if (upcoming.isNotEmpty) ...[
              const SizedBox(height: Space.m),
              _SectionTitle(title: l10n.upcomingPayments),
              const SizedBox(height: Space.m),
              _Upcoming(occurrences: upcoming, data: snapshot.data),
            ],
          ],
        ),
      ),
    );
  }

  Widget _envelope(BuildContext context, EnvelopeSummary envelope) =>
      EnvelopeCard(
        summary: envelope,
        fillHeight: true,
        onTap: () => context.go(
          Uri(
            path: Routes.transactions,
            queryParameters: {'envelope': envelope.envelope.id},
          ).toString(),
        ),
      );
}

/// Today's date, the period, the arrows to move between periods and the
/// settings button (R8).
class _Header extends ConsumerWidget {
  const _Header({required this.period, required this.today});

  final BudgetPeriod period;
  final CalendarDate today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final snapshot = ref.watch(snapshotProvider).value!;
    final current = snapshot.periodOf(today);
    final rule = snapshot.periodRule;
    final controller = ref.read(selectedPeriodStartProvider.notifier);
    final isCurrent = period == current;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Eyebrow(formatLongDate(context, today)),
              const SizedBox(height: Space.xs),
              Semantics(
                header: true,
                // One line: at a large text size, it shrinks rather than
                // breaking "December" in two.
                child: FittedLabel(
                  _periodTitle(context, period, today),
                  style: theme.textTheme.headlineMedium,
                  alignment: AlignmentDirectional.centerStart,
                ),
              ),
              if (!isCurrent)
                Pill(
                  label: l10n.backToToday,
                  icon: Icons.undo_rounded,
                  onTap: controller.showCurrent,
                ),
            ],
          ),
        ),
        const SizedBox(width: Space.s),
        DecoratedBox(
          decoration: ShapeDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            shape: const StadiumBorder(),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: l10n.previousPeriod,
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () =>
                    controller.show(rule.previous(period), current: current),
              ),
              IconButton(
                tooltip: l10n.nextPeriod,
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () =>
                    controller.show(rule.next(period), current: current),
              ),
            ],
          ),
        ),
        const SizedBox(width: Space.s),
        RoundIconButton(
          icon: Icons.settings_rounded,
          tooltip: l10n.navSettings,
          onPressed: () => context.go(Routes.settings),
        ),
      ],
    );
  }
}

/// "December" for a period that is a calendar month ("December 2025" in
/// another year), its dates otherwise: "28 Nov – 27 Dec".
String _periodTitle(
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
  final name = start.year == today.year
      ? DateFormat.LLLL(locale).format(date)
      : DateFormat.yMMMM(locale).format(date);
  return name.substring(0, 1).toUpperCase() + name.substring(1);
}

/// What is left in all envelopes, the days left, and a bar of what is
/// spent of what is allocated (R9).
class _AvailableTile extends StatelessWidget {
  const _AvailableTile({required this.summary, required this.today});

  final PeriodSummary summary;
  final CalendarDate today;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<BudgetColors>()!;
    final muted = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );
    final period = summary.period;
    final available = summary.available;
    final String days;
    if (today > period.end) {
      days = l10n.periodEnded;
    } else if (today < period.start) {
      days = l10n.periodStartsOn(formatShortDate(context, period.start));
    } else {
      days = l10n.daysLeft(period.daysRemaining(today));
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Eyebrow(l10n.homeAvailable)),
                const SizedBox(width: Space.s),
                Flexible(
                  child: Pill(
                    label: days,
                    dense: true,
                    background: theme.colorScheme.surfaceContainer,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.s),
            HeroAmount(
              amount: available,
              size: 48,
              color: available.isNegative ? colors.overspent : null,
            ),
            const SizedBox(height: Space.l),
            BudgetProgressBar.period(summary: summary),
            const SizedBox(height: 10),
            // Spent on the left, allocated on the right; one under the other
            // when they do not fit side by side (large text).
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: Space.s,
                children: [
                  Text(
                    l10n.homeSpent(money(context, summary.spent)),
                    style: muted,
                  ),
                  Text(
                    l10n.homeOfAllocated(money(context, summary.allocated)),
                    style: muted,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Per day and to allocate, side by side (R10). Outside the current period
/// there is no daily allowance: "to allocate" takes the whole width.
class _SmallTiles extends StatelessWidget {
  const _SmallTiles({required this.summary, required this.today});

  final PeriodSummary summary;
  final CalendarDate today;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<BudgetColors>()!;
    final daily = summary.dailyAllowance(today);
    final unallocated = summary.unallocated;
    final over = unallocated.isNegative;

    final toAllocate = _SmallTile(
      label: over ? l10n.homeOverAllocated : l10n.homeToAllocate,
      labelColor: over ? colors.overspent : null,
      amount: over ? -unallocated : unallocated,
      color: over ? colors.overspent : theme.colorScheme.primary,
      onTap: () => context.go(Routes.envelopes),
    );
    if (daily == null) return toAllocate;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _SmallTile(label: l10n.homePerDay, amount: daily),
          ),
          const SizedBox(width: Space.m),
          Expanded(child: toAllocate),
        ],
      ),
    );
  }
}

class _SmallTile extends StatelessWidget {
  const _SmallTile({
    required this.label,
    required this.amount,
    this.labelColor,
    this.color,
    this.onTap,
  });

  final String label;
  final Money amount;
  final Color? labelColor;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Eyebrow(label, color: labelColor),
            const SizedBox(height: Space.s),
            HeroAmount(amount: amount, size: 28, color: color),
          ],
        ),
      ),
    ),
  );
}

/// A section title in bold, with an optional pill on the right (R11).
class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: FittedLabel(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
              alignment: AlignmentDirectional.centerStart,
            ),
          ),
        ),
        if (actionLabel != null) Pill(label: actionLabel!, onTap: onAction),
      ],
    );
  }
}

/// The next recurring payments of the period, as one card of rows (R12).
class _Upcoming extends StatelessWidget {
  const _Upcoming({required this.occurrences, required this.data});

  final List<RecurringOccurrence> occurrences;
  final BudgetData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final envelopes = {for (final e in data.envelopes) e.id: e};
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.s),
        child: Column(
          children: [
            for (final occurrence in occurrences)
              ListTile(
                leading: switch (envelopes[occurrence.rule.envelopeId]) {
                  final envelope? => EnvelopeAvatar.of(envelope, square: true),
                  null => const Icon(Icons.schedule_rounded),
                },
                title: Text(
                  occurrence.rule.name,
                  style: theme.textTheme.titleSmall,
                ),
                subtitle: Text(formatLongDate(context, occurrence.dueDate)),
                trailing: Text(
                  money(context, occurrence.amount),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                onTap: () => context.go(Routes.recurring),
              ),
          ],
        ),
      ),
    );
  }
}
