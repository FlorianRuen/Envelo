import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../shell/empty_state.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: EmptyState(
        icon: Icons.savings_outlined,
        title: l10n.homeEmptyTitle,
        body: l10n.homeEmptyBody,
        comingSoon: true,
      ),
    );
  }
}
