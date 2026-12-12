import 'package:envelo_core/envelo_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
import '../../widgets/period_capsule.dart';
import '../../widgets/pill.dart';
import '../../widgets/round_icon_button.dart';
import 'finish_setup.dart';
import 'notifications_invite.dart';

/// Home (spec 0004, R8 to R12; spec 0019, R1 to R8): the period, what is
/// available with what is spent, to come and in envelopes, the income and
/// what is left to allocate, "Finish setting up" or the invitation to turn
/// notifications on (spec 0015), the envelopes in a grid, the upcoming
/// payments.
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
    // Only the envelopes used in the period shown, Misc always (spec 0017,
    // R17); the totals are those of every envelope.
    final envelopes = summary.usedEnvelopes;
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
            const FinishSetupCard(),
            // Spec 0015: never with "Finish setting up".
            const NotificationsInviteCard(),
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
        onTap: () => context.push(Routes.envelope(envelope.envelope.id)),
      );
}

/// Today's date, the period, the arrows to move between periods, the
/// Reports button (spec 0013, R1) and the settings button (R8).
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
                  formatPeriodTitle(context, period, today: today),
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
        PeriodCapsule(
          onPrevious: () =>
              controller.show(rule.previous(period), current: current),
          onNext: () => controller.show(rule.next(period), current: current),
        ),
        const SizedBox(width: Space.s),
        // Spec 0013, R1.
        RoundIconButton(
          icon: Icons.bar_chart_rounded,
          tooltip: l10n.reportsTitle,
          onPressed: () => context.go(Routes.reports),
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

/// What is left in all envelopes and the days left, the gauge of what is
/// left, "€1,333.29 spent · €26.98 to come" and "of €1,445.00 in
/// envelopes" under it, then the income row (spec 0019, R1, R2, R4).
class _AvailableTile extends StatelessWidget {
  const _AvailableTile({required this.summary, required this.today});

  final PeriodSummary summary;
  final CalendarDate today;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final period = summary.period;
    final String days;
    if (today > period.end) {
      days = l10n.periodEnded;
    } else if (today < period.start) {
      days = l10n.periodStartsOn(formatShortDate(context, period.start));
    } else {
      days = l10n.daysLeft(period.daysRemaining(today));
    }

    // The amounts read as one, the income row as a button of its own.
    return Card(
      semanticContainer: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, Space.s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MergeSemantics(child: _amounts(context, days)),
            const SizedBox(height: Space.m),
            const Divider(height: 1),
            _IncomeRow(summary: summary),
          ],
        ),
      ),
    );
  }

  Widget _amounts(BuildContext context, String days) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<BudgetColors>()!;
    final muted = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );
    final available = summary.available;
    final spent = money(context, summary.spent);
    return Column(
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
        // Spent and to come on the left, in envelopes on the right; one
        // under the other when they do not fit side by side (large
        // text).
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: Space.s,
            children: [
              Text(
                summary.upcoming.isZero
                    ? l10n.homeSpent(spent)
                    : l10n.spentToCome(spent, money(context, summary.upcoming)),
                style: muted,
              ),
              Text(
                l10n.homeOfEnvelopes(money(context, summary.allocated)),
                style: muted,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Income €2,400.00 · €955.00 to allocate", the part after "·" in the
/// accent colour; "· €45.00 over-allocated" in the overspent colour when
/// more is allocated than earned. Opens Envelopes (spec 0019, R2).
class _IncomeRow extends StatelessWidget {
  const _IncomeRow({required this.summary});

  final PeriodSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<BudgetColors>()!;
    final unallocated = summary.unallocated;
    final over = unallocated.isNegative;
    final income = money(context, summary.income);
    final text = over
        ? l10n.homeIncomeOverAllocated(income, money(context, -unallocated))
        : l10n.homeIncomeToAllocate(income, money(context, unallocated));
    final style = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );
    final accent = style?.copyWith(
      color: over ? colors.overspent : theme.colorScheme.primary,
      fontWeight: FontWeight.w800,
    );
    // The part after "·", the amount to allocate and its word, stands out.
    final dot = text.indexOf('·');
    final split = dot < 0 ? text.length : dot + 1;

    void open() => context.go(Routes.envelopes);

    return Semantics(
      button: true,
      label: text,
      excludeSemantics: true,
      onTap: open,
      child: InkWell(
        onTap: open,
        borderRadius: BorderRadius.circular(Space.s),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.s),
            child: Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: text.substring(0, split)),
                        TextSpan(text: text.substring(split), style: accent),
                      ],
                    ),
                    style: style,
                  ),
                ),
                const SizedBox(width: Space.s),
                Icon(
                  Icons.chevron_right_rounded,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
