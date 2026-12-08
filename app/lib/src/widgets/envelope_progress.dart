import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'envelope_visuals.dart';
import 'money.dart';

Color statusColor(BuildContext context, EnvelopeStatus status) {
  final colors = Theme.of(context).extension<BudgetColors>()!;
  return switch (status) {
    EnvelopeStatus.onTrack => colors.onTrack,
    EnvelopeStatus.nearLimit => colors.nearLimit,
    EnvelopeStatus.overspent => colors.overspent,
  };
}

/// One envelope of the period: icon, name, what is left and a progress bar
/// with spent (solid) and upcoming (lighter) parts.
class EnvelopeProgressTile extends StatelessWidget {
  const EnvelopeProgressTile({required this.summary, this.onTap, super.key});

  final EnvelopeSummary summary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = statusColor(context, summary.status);
    final allocated = summary.allocated.minor;
    double share(Money amount) => allocated <= 0
        ? (amount.isPositive ? 1 : 0)
        : (amount.minor / allocated).clamp(0, 1).toDouble();
    final spentShare = share(summary.spent);
    final usedShare = share(summary.spent + summary.upcoming);
    final available = summary.available;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            EnvelopeAvatar.of(summary.envelope),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          summary.envelope.name,
                          style: theme.textTheme.titleSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        available.isNegative
                            ? l10n.overspentBy(money(context, -available))
                            : l10n.leftAmount(money(context, available)),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: available.isNegative ? color : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      height: 8,
                      child: Stack(
                        children: [
                          Container(
                            color: theme.colorScheme.surfaceContainerHighest,
                          ),
                          FractionallySizedBox(
                            widthFactor: usedShare,
                            child: Container(
                              color: color.withValues(alpha: 0.35),
                            ),
                          ),
                          FractionallySizedBox(
                            widthFactor: spentShare,
                            child: Container(color: color),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
