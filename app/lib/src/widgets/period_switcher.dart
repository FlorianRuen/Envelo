import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../data/providers.dart';
import '../formatting/date_format.dart';

/// "‹ 28 nov. – 27 déc. ›": moves the displayed period back and forth, with
/// a shortcut back to the current one.
class PeriodSwitcher extends ConsumerWidget {
  const PeriodSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    final period = ref.watch(selectedPeriodProvider);
    if (snapshot == null || period == null) return const SizedBox.shrink();
    final today = ref.watch(todayProvider);
    final current = snapshot.periodOf(today);
    final controller = ref.read(selectedPeriodStartProvider.notifier);
    final rule = snapshot.periodRule;
    final isCurrent = period == current;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: l10n.previousPeriod,
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () =>
              controller.show(rule.previous(period), current: current),
        ),
        Flexible(
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: isCurrent ? null : controller.showCurrent,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    formatPeriod(context, period, today: today),
                    style: Theme.of(context).textTheme.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (!isCurrent)
                    Text(
                      l10n.backToCurrentPeriod,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: l10n.nextPeriod,
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: () => controller.show(rule.next(period), current: current),
        ),
      ],
    );
  }
}
