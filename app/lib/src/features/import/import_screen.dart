import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../routing/router.dart';
import '../../theme/tokens.dart';
import '../../widgets/row_card.dart';

/// Settings → Data and backup → Import: the import sources, one row each (spec 0009, R1).
/// A list, so that other sources can be added later.
class ImportScreen extends ConsumerWidget {
  const ImportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.importTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          RowCard(
            child: ListTile(
              leading: const IconDisc(Icons.account_balance_rounded),
              title: Text(l10n.importSourceBank),
              subtitle: Text(l10n.importSourceBankHint),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push(Routes.importBank),
            ),
          ),
        ],
      ),
    );
  }
}
