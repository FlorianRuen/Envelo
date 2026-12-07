import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../shell/empty_state.dart';

class EnvelopesScreen extends StatelessWidget {
  const EnvelopesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navEnvelopes)),
      body: EmptyState(
        icon: Icons.mail_outline,
        title: l10n.envelopesEmptyTitle,
        body: l10n.envelopesEmptyBody,
        comingSoon: true,
      ),
    );
  }
}
