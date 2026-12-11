import 'package:envelo_core/envelo_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/eyebrow.dart';
import '../../widgets/fitted_label.dart';
import '../../widgets/money.dart';
import '../../widgets/round_icon_button.dart';

/// What the envelope editor did, when it closed on its own.
enum EnvelopeEditorResult { saved, archived }

/// Opens the envelope editor full height, above the navigation (spec 0008,
/// R15): a new envelope, or [existing] with its [allocation] of the current
/// period.
Future<EnvelopeEditorResult?> showEnvelopeEditor(
  BuildContext context, {
  Envelope? existing,
  Money? allocation,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute<EnvelopeEditorResult>(
    fullscreenDialog: true,
    builder: (_) => EnvelopeEditor(existing: existing, allocation: allocation),
  ),
);

/// The envelope as it will look and its name, the amount per period, its
/// icon and colour; "Archive envelope" when editing one other than Misc
/// (spec 0008, R15 to R19).
class EnvelopeEditor extends ConsumerStatefulWidget {
  const EnvelopeEditor({this.existing, this.allocation, super.key});

  final Envelope? existing;
  final Money? allocation;

  @override
  ConsumerState<EnvelopeEditor> createState() => _EnvelopeEditorState();
}

class _EnvelopeEditorState extends ConsumerState<EnvelopeEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  final _amount = TextEditingController();
  late String? _icon = widget.existing?.icon ?? 'misc';
  late int? _color = widget.existing?.color ?? envelopeColors.first;

  /// Whether the colour was picked by hand, or belongs to an existing
  /// envelope: picking an icon then leaves it alone. Otherwise the icon
  /// brings its suggested colour (spec 0002, R18).
  late bool _colorChosen = _editing;
  bool _saving = false;

  bool get _editing => widget.existing != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_amount.text.isEmpty && widget.allocation != null) {
      _amount.text = amountInputText(context, widget.allocation);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final snapshot = ref.read(snapshotProvider).value!;
    final amount =
        Money.tryParse(_amount.text, snapshot.currency) ??
        Money.zero(snapshot.currency);
    final from = snapshot.periodOf(ref.read(todayProvider)).start;
    final repository = ref.read(repositoryProvider);
    setState(() => _saving = true);
    try {
      if (_editing) {
        final envelope = widget.existing!;
        await repository.updateEnvelope(
          envelope.id,
          name: _name.text.trim(),
          icon: _icon,
          color: _color,
        );
        if (amount != widget.allocation) {
          await repository.setAllocation(
            envelope.id,
            from: from,
            amount: amount,
          );
        }
      } else {
        await repository.createEnvelope(
          name: _name.text.trim(),
          allocation: amount,
          from: from,
          icon: _icon,
          color: _color,
        );
      }
      if (mounted) Navigator.of(context).pop(EnvelopeEditorResult.saved);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Archives the envelope from the current period, after the confirmation
  /// of today (R19).
  Future<void> _archive() async {
    final l10n = AppLocalizations.of(context);
    final envelope = widget.existing!;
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
    if (confirmed != true || !mounted) return;
    final snapshot = ref.read(snapshotProvider).value!;
    final current = snapshot.periodOf(ref.read(todayProvider));
    await ref
        .read(repositoryProvider)
        .archiveEnvelope(envelope.id, on: current.start);
    if (mounted) Navigator.of(context).pop(EnvelopeEditorResult.archived);
  }

  void _pickIcon(String key) => setState(() {
    _icon = key;
    if (!_colorChosen) {
      _color = envelopeIconChoices[key]?.suggestedColor ?? _color;
    }
  });

  void _pickColor(int color) => setState(() {
    _color = color;
    _colorChosen = true;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final snapshot = ref.watch(snapshotProvider).value;
    if (snapshot == null) return const Scaffold();
    final currency = snapshot.currency;
    final overspent = theme.extension<BudgetColors>()!.overspent;
    final existing = widget.existing;

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.s,
              Space.screen,
              Space.l,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(title: _editing ? l10n.editEnvelope : l10n.newEnvelope),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(
                      top: Space.xl,
                      bottom: Space.l,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            EnvelopeAvatar(
                              icon: _icon,
                              color: _color,
                              size: 56,
                              square: true,
                            ),
                            const SizedBox(width: Space.m),
                            Expanded(
                              child: TextFormField(
                                controller: _name,
                                autofocus: !_editing,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                decoration: InputDecoration(
                                  labelText: l10n.name,
                                ),
                                validator: (text) => (text ?? '').trim().isEmpty
                                    ? l10n.nameRequired
                                    : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Space.xl),
                        Eyebrow(l10n.perPeriodEyebrow),
                        const SizedBox(height: Space.s),
                        _LargeAmountField(
                          controller: _amount,
                          currency: currency,
                          label: l10n.allocationPerPeriod,
                          validator: (text) {
                            if ((text ?? '').trim().isEmpty) return null;
                            final value = Money.tryParse(text!, currency);
                            return value == null || value.isNegative
                                ? l10n.amountInvalid
                                : null;
                          },
                        ),
                        if (_editing)
                          Padding(
                            padding: const EdgeInsets.only(top: Space.s),
                            child: Text(
                              l10n.allocationChangeHint,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        const SizedBox(height: Space.xl),
                        Eyebrow(l10n.iconEyebrow),
                        const SizedBox(height: Space.m - 2),
                        _IconGrid(
                          selected: _icon,
                          color: _color,
                          onSelected: _pickIcon,
                        ),
                        const SizedBox(height: Space.xl),
                        Eyebrow(l10n.colorEyebrow),
                        const SizedBox(height: Space.m - 2),
                        _ColorDiscs(selected: _color, onSelected: _pickColor),
                        if (existing != null && !existing.isDefault) ...[
                          const SizedBox(height: Space.xl),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: overspent,
                              minimumSize: const Size.fromHeight(48),
                            ),
                            onPressed: _saving ? null : _archive,
                            icon: const Icon(Icons.archive_outlined),
                            label: Text(l10n.archiveEnvelopeButton),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    textStyle: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  onPressed: _saving ? null : _save,
                  child: FittedLabel(_editing ? l10n.save : l10n.create),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Close and the title, centred (R15).
class _Header extends StatelessWidget {
  const _Header({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final material = MaterialLocalizations.of(context);
    return Row(
      children: [
        RoundIconButton(
          icon: Icons.close_rounded,
          tooltip: material.closeButtonTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        ),
        // Keeps the title in the middle.
        const SizedBox(width: 48),
      ],
    );
  }
}

/// An amount in large type, typed with the phone's number keyboard (R17),
/// on a rounded field. [label] is what screen readers say for it.
class _LargeAmountField extends StatelessWidget {
  const _LargeAmountField({
    required this.controller,
    required this.currency,
    required this.label,
    this.validator,
  });

  final TextEditingController controller;
  final Currency currency;
  final String label;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.displaySmall?.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: -1,
    );
    return Semantics(
      label: label,
      child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[\d.,\s]')),
        ],
        style: style,
        decoration: InputDecoration(
          hintText: '0',
          hintStyle: style?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          suffixText: currencySymbol(context, currency),
          suffixStyle: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
          filled: true,
          fillColor: theme.colorScheme.surfaceContainerLow,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: Space.l + 2,
            vertical: Space.m,
          ),
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(Radii.row)),
            borderSide: BorderSide.none,
          ),
          enabledBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(Radii.row)),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: const BorderRadius.all(Radius.circular(Radii.row)),
            borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
          ),
        ),
        validator: validator,
      ),
    );
  }
}

/// The curated icons as rounded squares (R18): the chosen one in its
/// colour, with an accent outline.
class _IconGrid extends StatelessWidget {
  const _IconGrid({
    required this.selected,
    required this.color,
    required this.onSelected,
  });

  final String? selected;
  final int? color;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tint = envelopeColor(context, color);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.iconSquare + 2),
    );
    // As many squares of about 52 as fit, stretched to the whole width.
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = _cellSize(constraints.maxWidth, 52, Space.s);
        return Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            for (final MapEntry(key: key, value: icon) in envelopeIcons.entries)
              Semantics(
                button: true,
                selected: key == selected,
                child: Material(
                  color: key == selected
                      ? Color.alphaBlend(
                          tint.withValues(alpha: 0.16),
                          colors.surfaceContainerLow,
                        )
                      : colors.surfaceContainerLow,
                  shape: shape.copyWith(
                    side: BorderSide(
                      color: key == selected
                          ? colors.primary
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: InkWell(
                    customBorder: shape,
                    onTap: () => onSelected(key),
                    child: SizedBox.square(
                      dimension: size,
                      child: Icon(
                        icon,
                        size: 24,
                        color: key == selected ? tint : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The side of each cell when as many cells of about [ideal] as fit in
/// [width], [gap] apart, are stretched to fill it.
double _cellSize(double width, double ideal, double gap) {
  final columns = ((width + gap) / (ideal + gap)).floor().clamp(1, 100);
  return (width - gap * (columns - 1)) / columns;
}

/// The palette as discs (R18), the chosen one with a check.
class _ColorDiscs extends StatelessWidget {
  const _ColorDiscs({required this.selected, required this.onSelected});

  final int? selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = _cellSize(constraints.maxWidth, 44, Space.s + 2);
        return Wrap(
          spacing: Space.s + 2,
          runSpacing: Space.s + 2,
          children: [
            for (final color in envelopeColors)
              Semantics(
                button: true,
                selected: selected == color,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => onSelected(color),
                  child: CircleAvatar(
                    radius: size / 2,
                    backgroundColor: envelopeColor(context, color),
                    child: selected == color
                        ? Icon(
                            Icons.check_rounded,
                            color:
                                ThemeData.estimateBrightnessForColor(
                                      envelopeColor(context, color),
                                    ) ==
                                    Brightness.dark
                                ? Colors.white
                                : Colors.black,
                          )
                        : null,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
