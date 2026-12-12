import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/tokens.dart';
import 'budget_progress_bar.dart';
import 'envelope_status.dart';
import 'envelope_visuals.dart';
import 'left_amount.dart';
import 'money.dart';
import 'pill.dart';

/// One envelope of the period, as a tile of the home grid (spec 0004,
/// R11; spec 0019, R5 to R8): its icon on a tinted rounded square, the
/// status when it is not on track, its name, what is left in large type
/// with its word ("€41.60 left", "€22.50 over"), the gauge of what is left,
/// then "€278.40 spent of €320.00", or "€13.49 spent · €26.98 to come".
///
/// Screen readers read it as one sentence: "Groceries, €41.60 left of
/// €320.00, near the limit" (spec 0019, R17).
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
    final spent = money(context, summary.spent);

    return Semantics(
      label: envelopeSentence(context, summary),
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
                LeftAmount(
                  summary: summary,
                  amountStyle: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: available.isNegative ? color : null,
                  ),
                  wordStyle: theme.textTheme.labelMedium?.copyWith(
                    color: muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (fillHeight) const Spacer(),
                const SizedBox(height: Space.m),
                BudgetProgressBar(summary: summary),
                const SizedBox(height: Space.s),
                Text(
                  summary.upcoming.isZero
                      ? l10n.envelopeSpentOf(
                          spent,
                          money(context, summary.allocated),
                        )
                      : l10n.spentToCome(
                          spent,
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
