import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_import/envelo_import.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/tokens.dart';
import 'bank_import.dart';
import 'columns_screen.dart';

/// How the files are chosen; tests replace it.
typedef PickBankFiles = Future<List<BankFile>> Function(String title);

Future<List<BankFile>> _pickWithSystem(String title) async {
  final picked = await FilePicker.pickFiles(dialogTitle: title);
  return [
    for (final file in picked)
      BankFile.bytes(file.name, await file.readAsBytes()),
  ];
}

final pickBankFilesProvider = Provider<PickBankFiles>((ref) => _pickWithSystem);

/// Choosing the bank files, or pasting their text (spec 0009, R3 to R5,
/// R8). Calls [onRead] with the lines once every file is read; used by
/// Settings → Data and backup → Import and by the quick start.
class BankExportScreen extends ConsumerStatefulWidget {
  const BankExportScreen({
    required this.currency,
    required this.onRead,
    this.title,
    this.header,
    super.key,
  });

  final Currency currency;
  final void Function(BuildContext context, BankFilesRead files) onRead;

  /// The app bar title; "From a bank export" by default.
  final String? title;

  /// Shown above the choices, such as the quick start's progress.
  final Widget? header;

  @override
  ConsumerState<BankExportScreen> createState() => _BankExportScreenState();
}

class _BankExportScreenState extends ConsumerState<BankExportScreen> {
  final _paste = TextEditingController();
  var _pasting = false;
  var _reading = false;
  String? _error;

  @override
  void dispose() {
    _paste.dispose();
    super.dispose();
  }

  Future<void> _choose() async {
    final l10n = AppLocalizations.of(context);
    final files = await ref.read(pickBankFilesProvider)(l10n.importChooseFiles);
    if (files.isEmpty || !mounted) return;
    await _read(files);
  }

  Future<void> _readPasted() async {
    if (_paste.text.trim().isEmpty) return;
    await _read([BankFile.pasted(_paste.text)]);
  }

  String _message(AppLocalizations l10n, FilesFailed failed) =>
      switch (failed.problem) {
        BankExportProblem.unreadable => l10n.importUnreadable,
        BankExportProblem.otherFormat => l10n.importUnsupportedFormat,
        BankExportProblem.balancesOnly => l10n.importBalancesOnly,
        BankExportProblem.otherCurrency => l10n.importWrongCurrency(
          failed.currencyCode ?? '?',
          widget.currency.code,
        ),
      };

  Future<void> _read(List<BankFile> files) async {
    final l10n = AppLocalizations.of(context);
    final store = ref.read(csvMappingStoreProvider);
    setState(() {
      _reading = true;
      _error = null;
    });
    // Let the progress indicator show before the work.
    await Future<void>.delayed(const Duration(milliseconds: 16));
    final chosen = <int, CsvMapping>{};
    while (true) {
      if (!mounted) return;
      final result = readFilesWithStore(
        files,
        widget.currency,
        store,
        chosen: chosen,
      );
      switch (result) {
        case FilesReadOk(:final files):
          setState(() => _reading = false);
          widget.onRead(context, files);
          return;
        case FilesFailed():
          setState(() {
            _reading = false;
            _error = _message(l10n, result);
          });
          return;
        case FilesNeedMapping(:final index, :final preview):
          final mapping = await Navigator.of(context).push<CsvMapping>(
            MaterialPageRoute(
              builder: (context) => ColumnsScreen(preview: preview),
            ),
          );
          if (mapping == null) {
            if (mounted) setState(() => _reading = false);
            return;
          }
          await store.save(preview, mapping);
          chosen[index] = mapping;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title ?? l10n.importSourceBank)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Space.screen),
          children: [
            ?widget.header,
            Text(
              l10n.importHowTo,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: Space.l),
            FilledButton.icon(
              onPressed: _reading ? null : _choose,
              icon: const Icon(Icons.upload_file_rounded),
              label: Text(l10n.importChooseFiles),
            ),
            const SizedBox(height: Space.s),
            OutlinedButton.icon(
              onPressed: _reading
                  ? null
                  : () => setState(() => _pasting = !_pasting),
              icon: const Icon(Icons.content_paste_rounded),
              label: Text(l10n.importPaste),
            ),
            if (_pasting) ...[
              const SizedBox(height: Space.m),
              TextField(
                controller: _paste,
                minLines: 4,
                maxLines: 10,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                ),
                decoration: InputDecoration(
                  hintText: l10n.importPasteHint,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: Space.s),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.tonal(
                  onPressed: _reading ? null : _readPasted,
                  child: Text(l10n.importRead),
                ),
              ),
            ],
            if (_reading) ...[
              const SizedBox(height: Space.l),
              Semantics(
                liveRegion: true,
                child: Row(
                  children: [
                    const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: Space.m),
                    Text(l10n.importReading),
                  ],
                ),
              ),
            ],
            if (_error case final error?) ...[
              const SizedBox(height: Space.l),
              Semantics(
                liveRegion: true,
                child: Card(
                  color: theme.colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(Space.m),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          color: theme.colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: Space.m),
                        Expanded(
                          child: Text(
                            error,
                            style: TextStyle(
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
