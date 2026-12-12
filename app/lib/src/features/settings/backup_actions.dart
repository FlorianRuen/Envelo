import 'dart:convert';

import 'package:envelo_data/envelo_data.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show Uint8List;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../home/finish_setup.dart';

/// How a backup file is saved: the system's save screen, where the person
/// chooses the place. Returns false when they cancel. Tests replace it.
typedef SaveBackupFile = Future<bool> Function({
  required String title,
  required String fileName,
  required Uint8List bytes,
});

Future<bool> _saveWithSystem({
  required String title,
  required String fileName,
  required Uint8List bytes,
}) async =>
    await FilePicker.saveFile(
      dialogTitle: title,
      fileName: fileName,
      mimeType: 'application/json',
      allowedExtensions: const ['json'],
      bytes: bytes,
    ) !=
    null;

final saveBackupFileProvider = Provider<SaveBackupFile>(
  (ref) => _saveWithSystem,
);

/// Saves a full backup of the budget to a file the person chooses. Returns
/// once the save screen is closed, whatever happened.
Future<void> exportBackup(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final json = await ref.read(backupServiceProvider).export();
    final bytes = Uint8List.fromList(utf8.encode(json));
    final today = ref.read(todayProvider);
    final saved = await ref.read(saveBackupFileProvider)(
      title: l10n.exportBackup,
      fileName: 'envelo-backup-$today.json',
      bytes: bytes,
    );
    if (!saved) return; // Cancelled.
    messenger.showSnackBar(SnackBar(content: Text(l10n.backupSaved)));
  } on Object catch (error) {
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.backupFailed(error.toString()))),
    );
  }
}

/// Replaces the budget with a backup file, after confirmation when a budget
/// already exists.
Future<void> restoreBackup(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final hasBudget = ref.read(snapshotProvider).value != null;

  final picked = await FilePicker.pickFile(dialogTitle: l10n.restoreBackup);
  if (picked == null || !context.mounted) return;

  if (hasBudget) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.restoreBackupTitle),
        content: Text(l10n.restoreBackupBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.restore),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
  }

  try {
    final bytes = await picked.readAsBytes();
    // Read now: on Welcome, this screen goes away once the budget exists.
    final finishSetup = ref.read(finishSetupProvider.notifier);
    await ref.read(backupServiceProvider).restore(utf8.decode(bytes));
    // A restored budget never shows "Finish setting up" (spec 0003, R8).
    await finishSetup.close();
    messenger.showSnackBar(SnackBar(content: Text(l10n.backupRestored)));
  } on BackupFormatException {
    messenger.showSnackBar(SnackBar(content: Text(l10n.backupInvalid)));
  } on FormatException {
    messenger.showSnackBar(SnackBar(content: Text(l10n.backupInvalid)));
  }
}
