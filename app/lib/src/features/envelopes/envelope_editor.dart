import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/providers.dart';
import '../../widgets/envelope_visuals.dart';
import '../../widgets/money.dart';
import '../../widgets/app_sheet.dart';

/// Creates an envelope, or edits [existing] with its current [allocation].
Future<void> showEnvelopeEditor(
  BuildContext context, {
  Envelope? existing,
  Money? allocation,
}) => showAppSheet<void>(
  context,
  (_) => EnvelopeEditor(existing: existing, allocation: allocation),
);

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
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final currency = ref.watch(snapshotProvider).value!.currency;

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  EnvelopeAvatar(icon: _icon, color: _color, size: 48),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      _editing ? l10n.editEnvelope : l10n.newEnvelope,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                autofocus: !_editing,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l10n.name),
                validator: (text) =>
                    (text ?? '').trim().isEmpty ? l10n.nameRequired : null,
              ),
              const SizedBox(height: 16),
              AmountField(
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
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    l10n.allocationChangeHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Text(l10n.icon, style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final MapEntry(key: key, value: icon)
                      in envelopeIcons.entries)
                    IconButton(
                      isSelected: _icon == key,
                      style: IconButton.styleFrom(
                        backgroundColor: _icon == key
                            ? envelopeColor(
                                context,
                                _color,
                              ).withValues(alpha: 0.2)
                            : null,
                      ),
                      icon: Icon(icon),
                      onPressed: () => setState(() {
                        _icon = key;
                        if (!_colorChosen) {
                          _color =
                              envelopeIconChoices[key]?.suggestedColor ??
                              _color;
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(l10n.color, style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final color in envelopeColors)
                    InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => setState(() {
                        _color = color;
                        _colorChosen = true;
                      }),
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: envelopeColor(context, color),
                        child: _color == color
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
                ],
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_editing ? l10n.save : l10n.create),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
