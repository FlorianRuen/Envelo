import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/tokens.dart';
import 'envelope_status.dart';
import 'envelope_visuals.dart';
import 'money.dart';
import 'pill_strip.dart';

/// The envelopes as tiles in a row that scrolls sideways (spec 0004, R16):
/// icon, name, what is left. In add expense and the recurring payment
/// editor (spec 0008, R26). The chosen one has an accent outline, and is scrolled into
/// view when the screen opens.
///
/// The envelopes used in the period of [summaries] come first, then the
/// others, each in the order given; a tile of an envelope not used reads
/// "No amount" (spec 0017, R19).
class EnvelopePicker extends StatefulWidget {
  const EnvelopePicker({
    required this.envelopes,
    required this.summaries,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<Envelope> envelopes;
  final Map<String, EnvelopeSummary> summaries;
  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  State<EnvelopePicker> createState() => _EnvelopePickerState();
}

class _EnvelopePickerState extends State<EnvelopePicker> {
  final _selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.selected != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final selected = _selectedKey.currentContext;
        if (selected != null && selected.mounted) {
          scrollIntoRow(selected);
        }
      });
    }
  }

  bool _used(Envelope envelope) =>
      widget.summaries[envelope.id]?.isUsed ?? false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final envelopes = [
      ...widget.envelopes.where(_used),
      ...widget.envelopes.where((e) => !_used(e)),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final envelope in envelopes)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: Space.s + 2),
                child: _tile(context, envelope, l10n, theme, muted),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    Envelope envelope,
    AppLocalizations l10n,
    ThemeData theme,
    Color muted,
  ) {
    final selected = envelope.id == widget.selected;
    final summary = widget.summaries[envelope.id];
    final available = summary?.available;
    final String? left = available == null
        ? null
        : !summary!.isUsed
        ? l10n.envelopesNoAmount
        : available.isNegative
        ? statusLabel(context, EnvelopeStatus.overspent)
        : l10n.leftAmount(money(context, available));
    return Semantics(
      key: selected ? _selectedKey : null,
      button: true,
      selected: selected,
      label: [envelope.name, ?left].join(', '),
      excludeSemantics: true,
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: selected ? theme.colorScheme.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          onTap: () => widget.onSelected(envelope.id),
          child: Container(
            width: 112,
            padding: const EdgeInsets.all(Space.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EnvelopeAvatar.of(envelope, size: 32, square: true),
                const SizedBox(height: Space.s + 2),
                Text(
                  envelope.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (left != null)
                  Text(
                    left,
                    maxLines: 2,
                    style: theme.textTheme.labelSmall?.copyWith(color: muted),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
