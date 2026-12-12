import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../routing/router.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/row_card.dart';
import 'backup_actions.dart';
import 'reset_everything.dart';
import 'settings_page.dart';

/// Settings → Data and backup (spec 0014, R3): Import, the backups, and
/// alone at the bottom, Reset everything.
class DataBackupScreen extends ConsumerWidget {
  const DataBackupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final danger = theme.extension<BudgetColors>()!.overspent;
    return SettingsPage(
      title: l10n.settingsDataBackup,
      children: [
        SettingsGroupTitle(l10n.settingsImport),
        RowCard(
          child: ListTile(
            leading: const IconDisc(Icons.account_balance_rounded),
            title: Text(l10n.settingsImport),
            subtitle: Text(l10n.settingsImportHint),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push(Routes.importSources),
          ),
        ),
        SettingsGroupTitle(l10n.dataBackupEyebrow),
        RowCard(
          child: ListTile(
            leading: const IconDisc(Icons.save_alt_rounded),
            title: Text(l10n.exportBackup),
            subtitle: Text(l10n.exportBackupHint),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => exportBackup(context, ref),
          ),
        ),
        RowCard(
          child: ListTile(
            leading: const IconDisc(Icons.restore_rounded),
            title: Text(l10n.restoreBackup),
            subtitle: Text(l10n.restoreBackupHint),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => restoreBackup(context, ref),
          ),
        ),
        const SizedBox(height: Space.xl),
        RowCard(
          child: ListTile(
            leading: IconDisc(Icons.delete_forever_rounded, color: danger),
            title: Text(l10n.resetEverything, style: TextStyle(color: danger)),
            subtitle: Text(l10n.resetEverythingHint),
            onTap: () => resetEverything(context, ref),
          ),
        ),
      ],
    );
  }
}

enum _ResetChoice { exportFirst, proceed }

/// The two dialogs of Reset everything (R5 to R7), then the erase. Cancel,
/// the back gesture or a tap outside erases nothing.
Future<void> resetEverything(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  while (true) {
    if (!context.mounted) return;
    final choice = await showDialog<_ResetChoice>(
      context: context,
      builder: (context) => const _ResetDialog(),
    );
    if (!context.mounted) return;
    switch (choice) {
      case _ResetChoice.exportFirst:
        // R6: the first dialog again once the save screen is closed,
        // whatever happened.
        await exportBackup(context, ref);
      case _ResetChoice.proceed:
        final error = await showDialog<Object>(
          context: context,
          builder: (context) => const _EraseDialog(),
        );
        if (error != null) {
          messenger.showSnackBar(
            SnackBar(content: Text(l10n.resetFailed(error.toString()))),
          );
        }
        return;
      case null:
        return;
    }
  }
}

/// R5: what is erased, with the offer to export a backup first.
class _ResetDialog extends StatelessWidget {
  const _ResetDialog();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final danger = Theme.of(context).extension<BudgetColors>()!.overspent;
    return AlertDialog(
      title: Text(l10n.resetTitle),
      content: SingleChildScrollView(child: Text(l10n.resetBody)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _ResetChoice.exportFirst),
          child: Text(l10n.resetExportFirst),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: danger),
          onPressed: () => Navigator.pop(context, _ResetChoice.proceed),
          child: Text(l10n.resetContinue),
        ),
      ],
    );
  }
}

/// R7: the last word, then the erase itself (R10). Closes with nothing once
/// erased, or with the error when nothing was erased.
class _EraseDialog extends ConsumerStatefulWidget {
  const _EraseDialog();

  @override
  ConsumerState<_EraseDialog> createState() => _EraseDialogState();
}

class _EraseDialogState extends ConsumerState<_EraseDialog> {
  var _busy = false;

  Future<void> _erase() async {
    setState(() => _busy = true);
    Object? error;
    try {
      await ref.read(resetEverythingProvider).run();
    } on Object catch (e) {
      error = e;
    }
    // Once erased, the router may have removed this dialog already, with
    // the pages under it.
    if (mounted) Navigator.pop(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final danger = theme.extension<BudgetColors>()!.overspent;
    return PopScope(
      // While it runs, the dialog ignores the back gesture and taps outside.
      canPop: !_busy,
      child: AlertDialog(
        title: Text(l10n.resetConfirmTitle),
        content: Text(l10n.resetConfirmBody),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: danger,
              foregroundColor: theme.colorScheme.onError,
              disabledBackgroundColor: _busy ? danger : null,
              disabledForegroundColor: _busy ? theme.colorScheme.onError : null,
            ),
            onPressed: _busy ? null : _erase,
            child: _busy
                ? SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.colorScheme.onError,
                      semanticsLabel: l10n.resetConfirm,
                    ),
                  )
                : Text(l10n.resetConfirm),
          ),
        ],
      ),
    );
  }
}
