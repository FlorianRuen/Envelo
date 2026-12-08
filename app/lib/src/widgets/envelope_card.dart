import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/tokens.dart';
import 'budget_progress_bar.dart';
import 'envelope_status.dart';
import 'envelope_visuals.dart';
import 'money.dart';
import 'pill.dart';

/// One envelope of the period, as a tile of the home grid (spec 0004,
/// R11): its icon on a tinted rounded square, the status when it is not on
/// track, its name, what is left in large type, a thin bar in the status
/// colour, then what is spent (and upcoming) of the allocation.
///
/// Screen readers read it as one sentence: "Groceries, €41.60 left of
/// €320.00, near the limit" (spec 0002, R23).
class EnvelopeCard extends StatelessWidget {
  const EnvelopeCard({
    required this.summary,
    this.onTap,
    this.fillHeight = false,
    super.key,
  });

  final EnvelopeSummary summary;
  final VoidCallback? onTap;

  /// In a row of tiles of the same height: the bar and the amounts under
  /// it go to the bottom, so that they line up from one tile to the next.
  final bool fillHeight;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    EnvelopeAvatar.of(summary.envelope, size: 36, square: true),
                    const SizedBox(width: Space.s),
                    if (status != EnvelopeStatus.onTrack)
                      Expanded(
                        // One line, shrunk at a large text size.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.topEnd,
                          child: Pill(label: word, color: color, dense: true),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: Space.m),
                Text(
                  summary.envelope.name,
                  style: theme.textTheme.titleSmall?.copyWith(color: muted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    money(context, available),
                    maxLines: 1,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: available.isNegative ? color : null,
                    ),
                  ),
                ),
                if (fillHeight) const Spacer(),
                const SizedBox(height: Space.m),
                BudgetProgressBar(summary: summary),
                const SizedBox(height: Space.s),
                Text(
                  summary.upcoming.isZero
                      ? l10n.spentOf(
                          money(context, summary.spent),
                          money(context, summary.allocated),
                        )
                      : l10n.envelopeUpcoming(
                          money(context, summary.spent),
                          money(context, summary.upcoming),
                        ),
                  style: theme.textTheme.labelSmall?.copyWith(color: muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
