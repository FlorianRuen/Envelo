import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/money.dart';
import 'envelope_editor.dart';

/// Envelopes of the current period with their allocations: create, edit,
/// reorder, archive.
class EnvelopesScreen extends ConsumerWidget {
  const EnvelopesScreen({super.key});

  Future<void> _archive(
    BuildContext context,
    WidgetRef ref,
    Envelope envelope,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.archiveEnvelopeTitle(envelope.name)),
        content: Text(l10n.archiveEnvelopeBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.archive),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final snapshot = ref.read(snapshotProvider).value!;
    final current = snapshot.periodOf(ref.read(todayProvider));
    await ref
        .read(repositoryProvider)
        .archiveEnvelope(envelope.id, on: current.start);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    if (snapshot == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final today = ref.watch(todayProvider);
    final summary = BudgetEngine.summarize(
      snapshot.data,
      snapshot.periodOf(today),
      today: today,
    );
    final envelopes = summary.envelopes
        .where((e) => e.envelope.isVisibleIn(summary.period))
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navEnvelopes)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showEnvelopeEditor(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.newEnvelope),
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _TotalRow(l10n.income, money(context, summary.income)),
                  _TotalRow(l10n.allocated, money(context, summary.allocated)),
                  const Divider(),
                  _TotalRow(
                    summary.unallocated.isNegative
                        ? l10n.overAllocatedLabel
                        : l10n.leftToAllocateLabel,
                    money(context, summary.unallocated.abs()),
                    emphasized: true,
                    color: summary.unallocated.isNegative
                        ? theme.colorScheme.error
                        : null,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ReorderableListView.builder(
              padding: const EdgeInsets.only(bottom: 96),
              itemCount: envelopes.length,
              // onReorderItem gives the index after removing the moved item,
              // unlike the deprecated onReorder.
              onReorderItem: (from, to) {
                final ids = envelopes.map((e) => e.envelope.id).toList();
                final moved = ids.removeAt(from);
                ids.insert(to, moved);
                ref.read(repositoryProvider).reorderEnvelopes(ids);
              },
              itemBuilder: (context, index) {
                final item = envelopes[index];
                final envelope = item.envelope;
                return ListTile(
                  key: ValueKey(envelope.id),
                  leading: EnvelopeAvatar.of(envelope),
                  title: Text(envelope.name),
                  subtitle: Text(
                    envelope.isDefault
                        ? l10n.defaultEnvelopeHint
                        : l10n.perPeriod(money(context, item.allocated)),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (envelope.isDefault)
                        Text(money(context, item.allocated))
                      else
                        PopupMenuButton<String>(
                          onSelected: (_) => _archive(context, ref, envelope),
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'archive',
                              child: Text(l10n.archive),
                            ),
                          ],
                        ),
                      ReorderableDragStartListener(
                        index: index,
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(Icons.drag_handle),
                        ),
                      ),
                    ],
                  ),
                  onTap: () => showEnvelopeEditor(
                    context,
                    existing: envelope,
                    allocation: item.allocated,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow(
    this.label,
    this.value, {
    this.emphasized = false,
    this.color,
  });

  final String label;
  final String value;
  final bool emphasized;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = emphasized
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style?.copyWith(color: color)),
        ],
      ),
    );
  }
}
