import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

/// The previous and next period, side by side in a capsule (spec 0004, R8):
/// on Home and on an envelope's screen (spec 0008, R11). A `null` callback
/// disables its arrow.
class PeriodCapsule extends StatelessWidget {
  const PeriodCapsule({
    required this.onPrevious,
    required this.onNext,
    super.key,
  });

  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: l10n.previousPeriod,
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: onPrevious,
          ),
          IconButton(
            tooltip: l10n.nextPeriod,
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}
