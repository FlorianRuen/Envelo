import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/tokens.dart';
import 'budget_progress_bar.dart';
import 'envelope_status.dart';
import 'envelope_visuals.dart';
import 'money.dart';

/// One envelope of the period, as a card (spec 0002, R15): its icon in its
/// colour on a tinted disc, its name, what is left, a thin progress bar in
/// the status colour, what is spent and upcoming, and the status word when
/// it is not on track.
///
/// Screen readers read it as one sentence: "Groceries, €41.60 left of
/// €320.00, near the limit" (R23).
class EnvelopeCard extends StatelessWidget {
  const EnvelopeCard({required this.summary, this.onTap, super.key});

  final EnvelopeSummary summary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final status = summary.status;
    final color = statusColor(context, status);
    final available = summary.available;
    final word = statusLabel(context, status);

    return Semantics(
      label: l10n.a11yEnvelopeCard(
        summary.envelope.name,
        money(context, available),
        money(context, summary.allocated),
        word.toLowerCase(),
      ),
      button: onTap != null,
      excludeSemantics: true,
      child: Card(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(Space.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    EnvelopeAvatar.of(summary.envelope, size: 36),
                    const SizedBox(width: Space.m),
                    Expanded(
                      child: Text(
                        summary.envelope.name,
                        style: theme.textTheme.titleSmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.m),
                Text(
                  available.isNegative
                      ? l10n.overspentBy(money(context, -available))
                      : l10n.leftAmount(money(context, available)),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: available.isNegative ? color : null,
                  ),
                ),
                const SizedBox(height: Space.s),
                BudgetProgressBar(summary: summary),
                const SizedBox(height: Space.s),
                Text(
                  summary.upcoming.isZero
                      ? l10n.spentOf(
                          money(context, summary.spent),
                          money(context, summary.allocated),
                        )
                      : l10n.spentOfWithUpcoming(
                          money(context, summary.spent),
                          money(context, summary.allocated),
                          money(context, summary.upcoming),
                        ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (status != EnvelopeStatus.onTrack) ...[
                  const SizedBox(height: Space.s),
                  Row(
                    children: [
                      Icon(statusIcon(status), size: 16, color: color),
                      const SizedBox(width: Space.xs),
                      Flexible(
                        child: Text(
                          word,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
