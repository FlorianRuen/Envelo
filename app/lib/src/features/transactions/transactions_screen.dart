import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../shell/empty_state.dart';

class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navTransactions)),
      body: EmptyState(
        icon: Icons.receipt_long_outlined,
        title: l10n.transactionsEmptyTitle,
        body: l10n.transactionsEmptyBody,
        comingSoon: true,
      ),
    );
  }
}
