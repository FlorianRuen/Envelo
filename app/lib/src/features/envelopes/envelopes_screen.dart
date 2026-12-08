import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../widgets/round_icon_button.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/money.dart';
import 'envelope_editor.dart';
import '../../theme/tokens.dart';
import '../../widgets/amount_row.dart';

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
      appBar: AppBar(
        title: Text(l10n.navEnvelopes),
        actions: [
          RoundIconButton(
            icon: Icons.add_rounded,
            tooltip: l10n.newEnvelope,
            onPressed: () => showEnvelopeEditor(context),
          ),
          const SizedBox(width: Space.s),
        ],
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.s,
              Space.screen,
              Space.s,
            ),
            child: Padding(
              padding: const EdgeInsets.all(Space.l),
              child: Column(
                children: [
                  AmountRow(label: l10n.income, amount: summary.income),
                  AmountRow(label: l10n.allocated, amount: summary.allocated),
                  const SizedBox(height: Space.s),
                  AmountRow(
                    label: summary.unallocated.isNegative
                        ? l10n.overAllocatedLabel
                        : l10n.leftToAllocateLabel,
                    amount: summary.unallocated.abs(),
                    strong: true,
                    amountColor: summary.unallocated.isNegative
                        ? theme.colorScheme.error
                        : null,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ReorderableListView.builder(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom + Space.xl,
              ),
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
                          child: Icon(Icons.drag_handle_rounded),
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
