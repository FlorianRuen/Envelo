import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';

/// One point of the intro (spec 0006, R3): its icon, title and text, shared
/// by the slides and the "What Envelo does" page of About (R9).
typedef IntroFeature = ({
  IconData icon,
  String Function(AppLocalizations l10n) title,
  String Function(AppLocalizations l10n) body,
});

/// The four points, in the order of the slides.
final List<IntroFeature> introFeatures = [
  (
    icon: Icons.mail_rounded,
    title: (l10n) => l10n.introEnvelopesTitle,
    body: (l10n) => l10n.introEnvelopesBody,
  ),
  (
    icon: Icons.event_repeat_rounded,
    title: (l10n) => l10n.introRecurringTitle,
    body: (l10n) => l10n.introRecurringBody,
  ),
  (
    icon: Icons.lock_rounded,
    title: (l10n) => l10n.introPrivateTitle,
    body: (l10n) => l10n.introPrivateBody,
  ),
  (
    icon: Icons.system_update_rounded,
    title: (l10n) => l10n.introUpdatesTitle,
    body: (l10n) => l10n.introUpdatesBody,
  ),
];
