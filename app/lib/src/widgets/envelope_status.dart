import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

/// The colour of an envelope status (spec 0002, R9), tuned for the theme.
Color statusColor(BuildContext context, EnvelopeStatus status) {
  final colors = Theme.of(context).extension<BudgetColors>()!;
  return switch (status) {
    EnvelopeStatus.onTrack => colors.onTrack,
    EnvelopeStatus.nearLimit => colors.nearLimit,
    EnvelopeStatus.overspent => colors.overspent,
  };
}

/// The word of an envelope status: a status is never said by colour alone
/// (R9).
String statusLabel(BuildContext context, EnvelopeStatus status) {
  final l10n = AppLocalizations.of(context);
  return switch (status) {
    EnvelopeStatus.onTrack => l10n.statusOnTrack,
    EnvelopeStatus.nearLimit => l10n.statusNearLimit,
    EnvelopeStatus.overspent => l10n.statusOverspent,
  };
}

/// The icon shown with the status word when the envelope is not on track.
IconData statusIcon(EnvelopeStatus status) => switch (status) {
  EnvelopeStatus.onTrack => Icons.check_circle_rounded,
  EnvelopeStatus.nearLimit => Icons.error_outline_rounded,
  EnvelopeStatus.overspent => Icons.warning_amber_rounded,
};
