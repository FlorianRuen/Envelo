import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import 'update_controller.dart';

/// Runs the daily update check when the app starts and, if a new version is
/// found, offers it in a snack bar. Its "Update" action starts the download
/// and calls [onUpdate] (which opens Settings, where progress shows).
///
/// Goes in `MaterialApp.builder`, below the app's [ScaffoldMessenger]. Does
/// nothing in builds without the updater.
class UpdatePrompt extends ConsumerStatefulWidget {
  const UpdatePrompt({required this.onUpdate, required this.child, super.key});

  final VoidCallback onUpdate;
  final Widget child;

  @override
  ConsumerState<UpdatePrompt> createState() => _UpdatePromptState();
}

class _UpdatePromptState extends ConsumerState<UpdatePrompt> {
  @override
  void initState() {
    super.initState();
    if (ref.read(updaterEnabledProvider)) {
      // After the first frame: providers cannot change while building.
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkOnStartup());
    }
  }

  Future<void> _checkOnStartup() async {
    final controller = ref.read(updateControllerProvider.notifier);
    final update = await controller.checkOnStartup();
    if (update == null || !mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(l10n.updatePrompt('${update.version}')),
        // Non-blocking: goes away on its own even though it has an action.
        // The update stays offered in Settings.
        duration: const Duration(seconds: 10),
        persist: false,
        action: SnackBarAction(
          label: l10n.updateAction,
          onPressed: () {
            unawaited(controller.downloadAndInstall());
            widget.onUpdate();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
