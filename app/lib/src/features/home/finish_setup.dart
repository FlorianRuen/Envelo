import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../routing/router.dart';
import '../../settings/app_settings.dart';
import '../../theme/tokens.dart';
import '../../widgets/eyebrow.dart';

/// What the "Finish setting up" card (spec 0003, R7) keeps on this device.
/// Device settings, not synced (Q5).
@immutable
class FinishSetupState {
  const FinishSetupState({
    this.active = false,
    this.envelopesSeen = false,
    this.closed = false,
  });

  /// Set when the quick start creates a budget. A restored backup and a
  /// budget made before the quick start never show the card (R8).
  final bool active;

  /// The envelopes screen has been opened once: "Review your envelopes" is
  /// ticked.
  final bool envelopesSeen;

  /// The card was dismissed, or every item was done once: it does not come
  /// back.
  final bool closed;
}

final finishSetupProvider =
    NotifierProvider<FinishSetupController, FinishSetupState>(
      FinishSetupController.new,
    );

class FinishSetupController extends Notifier<FinishSetupState> {
  static const _activeKey = 'finishSetup.active';
  static const _envelopesSeenKey = 'finishSetup.envelopesSeen';
  static const _closedKey = 'finishSetup.closed';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  FinishSetupState build() => FinishSetupState(
    active: _prefs.getBool(_activeKey) ?? false,
    envelopesSeen: _prefs.getBool(_envelopesSeenKey) ?? false,
    closed: _prefs.getBool(_closedKey) ?? false,
  );

  /// The quick start created a budget: the card starts over.
  Future<void> start() async {
    state = const FinishSetupState(active: true);
    await _prefs.setBool(_activeKey, true);
    await _prefs.remove(_envelopesSeenKey);
    await _prefs.remove(_closedKey);
  }

  Future<void> markEnvelopesSeen() async {
    if (state.envelopesSeen) return;
    state = FinishSetupState(
      active: state.active,
      envelopesSeen: true,
      closed: state.closed,
    );
    await _prefs.setBool(_envelopesSeenKey, true);
  }

  /// Dismissed, or all done: the card is gone for good on this device.
  Future<void> close() async {
    if (state.closed) return;
    state = FinishSetupState(
      active: state.active,
      envelopesSeen: state.envelopesSeen,
      closed: true,
    );
    await _prefs.setBool(_closedKey, true);
  }
}

/// The items of the card, ticked from the data where possible (spec 0003,
/// Data): more than one member, at least one recurring payment, the
/// envelopes screen opened. `null` when the card is not shown.
@immutable
class FinishSetupItems {
  const FinishSetupItems({
    required this.household,
    required this.recurring,
    required this.envelopes,
  });

  final bool household;
  final bool recurring;
  final bool envelopes;

  bool get allDone => household && recurring && envelopes;
}

final finishSetupItemsProvider = Provider<FinishSetupItems?>((ref) {
  final state = ref.watch(finishSetupProvider);
  final snapshot = ref.watch(snapshotProvider).value;
  if (!state.active || state.closed || snapshot == null) return null;
  return FinishSetupItems(
    household: snapshot.members.length > 1,
    recurring: snapshot.data.recurringRules.isNotEmpty,
    envelopes: state.envelopesSeen,
  );
});

/// Ticks "Review your envelopes" the first time the envelopes screen is
/// built.
class MarkEnvelopesSeen extends ConsumerStatefulWidget {
  const MarkEnvelopesSeen({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<MarkEnvelopesSeen> createState() => _MarkEnvelopesSeenState();
}

class _MarkEnvelopesSeenState extends ConsumerState<MarkEnvelopesSeen> {
  @override
  void initState() {
    super.initState();
    // Not while the tree builds: providers cannot change then.
    scheduleMicrotask(
      () => ref.read(finishSetupProvider.notifier).markEnvelopesSeen(),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// "Finish setting up" on Home (spec 0003, R7): up to three items, each
/// opening its screen, ticked when done; a button to dismiss it. Nothing
/// when it is not shown; its own space above it when it is.
class FinishSetupCard extends ConsumerWidget {
  const FinishSetupCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(finishSetupItemsProvider);
    if (items == null) return const SizedBox.shrink();
    if (items.allDone) {
      // Every item done once: gone for good, even if one is undone later.
      // Not while the tree builds: providers cannot change then.
      scheduleMicrotask(ref.read(finishSetupProvider.notifier).close);
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context);
    final card = Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, Space.s, Space.s, Space.s),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Eyebrow(l10n.finishSetupTitle)),
                IconButton(
                  tooltip: l10n.finishSetupDismiss,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () =>
                      ref.read(finishSetupProvider.notifier).close(),
                ),
              ],
            ),
            _Item(
              label: l10n.finishSetupHousehold,
              done: items.household,
              onTap: () => context.push(Routes.household),
            ),
            _Item(
              label: l10n.finishSetupRecurring,
              done: items.recurring,
              onTap: () => context.go(Routes.recurring),
            ),
            _Item(
              label: l10n.finishSetupEnvelopes,
              done: items.envelopes,
              onTap: () => context.go(Routes.envelopes),
            ),
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: Space.m),
      child: card,
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.label, required this.done, required this.onTap});

  final String label;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      checked: done,
      child: ListTile(
        contentPadding: const EdgeInsetsDirectional.only(end: Space.s),
        leading: Icon(
          done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          color: done ? colors.primary : colors.outline,
        ),
        title: Text(
          label,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: done ? colors.onSurfaceVariant : null,
            decoration: done ? TextDecoration.lineThrough : null,
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
