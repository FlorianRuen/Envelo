import 'package:envelo_core/envelo_core.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../formatting/date_format.dart';
import '../../routing/router.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/budget_progress_bar.dart';
import '../../widgets/envelope_status.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/eyebrow.dart';
import '../../widgets/fitted_label.dart';
import '../../widgets/fold_header.dart';
import '../../widgets/hero_amount.dart';
import '../../widgets/left_amount.dart';
import '../../widgets/money.dart';
import '../../widgets/round_icon_button.dart';
import 'envelope_editor.dart';

/// Envelopes of the current period (spec 0008, R5 to R9a): what is left to
/// allocate, the envelopes used in the period as one card of rows,
/// reordered by a long press, then those with no amount (spec 0017, R18),
/// and the archived ones folded under them.
class EnvelopesScreen extends ConsumerStatefulWidget {
  const EnvelopesScreen({super.key});

  @override
  ConsumerState<EnvelopesScreen> createState() => _EnvelopesScreenState();
}

class _EnvelopesScreenState extends ConsumerState<EnvelopesScreen> {
  bool _archivedOpen = false;

  /// The order just chosen, shown until the database gives it back, so
  /// that a dropped row does not jump back for a frame.
  List<String>? _pendingOrder;

  /// Moves the row at [from] of [envelopes] to [to]. The envelopes with no
  /// amount keep their places in [all]: the rows move among the places
  /// they had (spec 0017, R18).
  void _move(
    List<EnvelopeSummary> envelopes,
    List<EnvelopeSummary> all,
    int from,
    int to,
  ) {
    if (from == to || to < 0 || to >= envelopes.length) return;
    final ids = envelopes.map((e) => e.envelope.id).toList();
    final moved = ids.removeAt(from);
    ids.insert(to, moved);
    setState(() => _pendingOrder = ids);
    ref
        .read(repositoryProvider)
        .reorderEnvelopes(
          orderKeepingPlaces([for (final e in all) e.envelope.id], ids),
        );
  }

  @override
  Widget build(BuildContext context) {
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
    final visible = summary.envelopes
        .where((e) => e.envelope.isVisibleIn(summary.period))
        .toList();
    // Not used in the period: under "No amount" (spec 0017, R18).
    final unused = {for (final e in summary.unusedEnvelopes) e.envelope.id};
    final noAmount = [
      for (final e in visible)
        if (unused.contains(e.envelope.id)) e,
    ];
    var envelopes = [
      for (final e in visible)
        if (!unused.contains(e.envelope.id)) e,
    ];
    final pending = _pendingOrder;
    if (pending != null) {
      final stored = envelopes.map((e) => e.envelope.id).toList();
      if (_sameOrder(stored, pending) ||
          stored.length != pending.length ||
          !stored.every(pending.contains)) {
        _pendingOrder = null;
      } else {
        envelopes = [
          for (final id in pending)
            envelopes.firstWhere((e) => e.envelope.id == id),
        ];
      }
    }
    final archived =
        snapshot.data.envelopes
            .where(
              (e) => e.archivedOn != null && !e.isVisibleIn(summary.period),
            )
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                Space.screen,
                Space.m,
                Space.screen,
                0,
              ),
              sliver: SliverList.list(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: FittedLabel(
                            l10n.navEnvelopes,
                            style: theme.textTheme.headlineMedium,
                            alignment: AlignmentDirectional.centerStart,
                          ),
                        ),
                      ),
                      const SizedBox(width: Space.s),
                      RoundIconButton(
                        icon: Icons.add_rounded,
                        tooltip: l10n.newEnvelope,
                        onPressed: () => showEnvelopeEditor(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.l),
                  _ToAllocateTile(summary: summary),
                  const SizedBox(height: Space.l),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Space.screen),
              sliver: DecoratedSliver(
                decoration: ShapeDecoration(
                  color: theme.cardTheme.color ?? theme.colorScheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Radii.row),
                  ),
                ),
                sliver: SliverPadding(
                  padding: const EdgeInsets.symmetric(vertical: Space.s),
                  sliver: SliverReorderableList(
                    itemCount: envelopes.length,
                    // onReorderItem gives the index after removing the moved
                    // item, unlike the deprecated onReorder.
                    onReorderItem: (from, to) =>
                        _move(envelopes, visible, from, to),
                    proxyDecorator: (child, index, animation) => Material(
                      elevation: 6,
                      color: theme.cardTheme.color ?? theme.colorScheme.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radii.row),
                      ),
                      child: child,
                    ),
                    itemBuilder: (context, index) {
                      final item = envelopes[index];
                      return ReorderableDelayedDragStartListener(
                        key: ValueKey(item.envelope.id),
                        index: index,
                        // Its own ink, drawn above the card's colour.
                        child: Material(
                          type: MaterialType.transparency,
                          child: _EnvelopeRow(
                            summary: item,
                            onMoveUp: index > 0
                                ? () => _move(
                                    envelopes,
                                    visible,
                                    index,
                                    index - 1,
                                  )
                                : null,
                            onMoveDown: index < envelopes.length - 1
                                ? () => _move(
                                    envelopes,
                                    visible,
                                    index,
                                    index + 1,
                                  )
                                : null,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                Space.screen,
                0,
                Space.screen,
                bottom + Space.xl,
              ),
              sliver: SliverList.list(
                children: [
                  if (noAmount.isNotEmpty) ...[
                    const SizedBox(height: Space.l),
                    Semantics(
                      header: true,
                      child: Eyebrow(l10n.envelopesNoAmount),
                    ),
                    const SizedBox(height: Space.xs),
                    Text(
                      l10n.envelopesNoAmountHint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: Space.s),
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radii.row),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: Space.s),
                        child: Column(
                          children: [
                            for (final e in noAmount) _NoAmountRow(summary: e),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (archived.isNotEmpty) ...[
                    const SizedBox(height: Space.m),
                    FoldHeader(
                      title: l10n.archivedEnvelopes(archived.length),
                      open: _archivedOpen,
                      onTap: () =>
                          setState(() => _archivedOpen = !_archivedOpen),
                    ),
                    if (_archivedOpen)
                      Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Radii.row),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: Space.s,
                          ),
                          child: Column(
                            children: [
                              for (final envelope in archived)
                                _ArchivedRow(envelope: envelope),
                            ],
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static bool _sameOrder(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// TO ALLOCATE, its amount, a bar of what is allocated out of the income,
/// and the income and allocated amounts (R6). OVER-ALLOCATED, in the
/// overspent colour, when more is allocated than earned.
class _ToAllocateTile extends StatelessWidget {
  const _ToAllocateTile({required this.summary});

  final PeriodSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<BudgetColors>()!;
    final unallocated = summary.unallocated;
    final over = unallocated.isNegative;
    final color = over ? colors.overspent : theme.colorScheme.primary;
    final income = summary.income.minor;
    final allocated = summary.allocated.minor;
    final share = income <= 0
        ? (allocated > 0 ? 1.0 : 0.0)
        : (allocated / income).clamp(0, 1).toDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Eyebrow(
              over ? l10n.homeOverAllocated : l10n.homeToAllocate,
              color: over ? colors.overspent : null,
            ),
            const SizedBox(height: Space.s),
            HeroAmount(
              amount: over ? -unallocated : unallocated,
              size: 40,
              color: color,
            ),
            const SizedBox(height: Space.l),
            // The line under it says the same in words.
            ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  height: 6,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: theme.colorScheme.surfaceContainerHighest,
                      ),
                      FractionallySizedBox(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: share,
                        child: ColoredBox(color: color),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              l10n.envelopesIncomeAllocated(
                money(context, summary.income),
                money(context, summary.allocated),
              ),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// An envelope of the period (R7; spec 0019, R9): icon, name, "320 € per
/// period" (Misc: what it is for), what is left with its word in its
/// status colour ("€41.60 left", "€22.50 over"), the status word when not
/// on track, and the gauge of what is left. Tapping it opens its screen
/// (R8); screen readers can move it (R9).
class _EnvelopeRow extends StatelessWidget {
  const _EnvelopeRow({
    required this.summary,
    required this.onMoveUp,
    required this.onMoveDown,
  });

  final EnvelopeSummary summary;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final envelope = summary.envelope;
    final status = summary.status;
    final color = statusColor(context, status);
    final subtitle = envelope.isDefault
        ? l10n.defaultEnvelopeHint
        : l10n.perPeriod(money(context, summary.allocated));
    final word = statusLabel(context, status);

    void open() => context.push(Routes.envelope(envelope.id));

    return Semantics(
      label: envelopeSentence(context, summary),
      button: true,
      excludeSemantics: true,
      onTap: open,
      customSemanticsActions: {
        CustomSemanticsAction(label: l10n.moveUp): ?onMoveUp,
        CustomSemanticsAction(label: l10n.moveDown): ?onMoveDown,
      },
      child: InkWell(
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.m + 2,
            vertical: Space.s + 2,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  EnvelopeAvatar.of(envelope, size: 42, square: true),
                  const SizedBox(width: Space.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          envelope.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  // At most a third of the row: the name keeps its room at a
                  // large text size, and the amount shrinks to fit.
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width / 3,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        LeftAmount(
                          summary: summary,
                          alignment: AlignmentDirectional.centerEnd,
                          amountStyle: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: color,
                          ),
                          wordStyle: theme.textTheme.labelSmall?.copyWith(
                            color: muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (status != EnvelopeStatus.onTrack)
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerEnd,
                            child: Text(
                              word,
                              maxLines: 1,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: color,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.s),
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 42 + Space.m),
                child: BudgetProgressBar(summary: summary, height: 4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [ids] (every envelope of the list, in its order) with the envelopes of
/// [moved] put back in the order of [moved], in the places they had among
/// [ids]; the others keep theirs (spec 0017, R18). Reordering [A, B, C]
/// where B has no amount to C, A gives [C, B, A].
List<String> orderKeepingPlaces(List<String> ids, List<String> moved) {
  final chosen = moved.toSet();
  var next = 0;
  return [
    for (final id in ids)
      if (chosen.contains(id)) moved[next++] else id,
  ];
}

/// An envelope not used in the period, under "No amount" (spec 0017,
/// R18): icon, name, "€0 per period", no amount and no gauge. Tapping it
/// opens its screen, where Edit gives it an amount.
class _NoAmountRow extends StatelessWidget {
  const _NoAmountRow({required this.summary});

  final EnvelopeSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final envelope = summary.envelope;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.m + 2),
      leading: EnvelopeAvatar.of(envelope, size: 42, square: true),
      title: Text(
        envelope.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        l10n.perPeriod(money(context, summary.allocated)),
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      onTap: () => context.push(Routes.envelope(envelope.id)),
    );
  }
}

/// An archived envelope (R9a): icon, name, "Archived on 1 Nov". Opens its
/// screen, read-only.
class _ArchivedRow extends StatelessWidget {
  const _ArchivedRow({required this.envelope});

  final Envelope envelope;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.m + 2),
      leading: EnvelopeAvatar.of(envelope, size: 42, square: true),
      title: Text(
        envelope.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        l10n.archivedOnDate(formatShortDate(context, envelope.archivedOn!)),
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => context.push(Routes.envelope(envelope.id)),
    );
  }
}
