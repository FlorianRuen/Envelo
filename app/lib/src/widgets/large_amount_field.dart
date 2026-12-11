import 'package:envelo_core/envelo_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'money.dart';

/// An amount in large type, typed with the phone's number keyboard, on a
/// rounded field: the editors of spec 0008 (R17, R26, R32). [label] is what screen readers say for it.
class LargeAmountField extends StatelessWidget {
  const LargeAmountField({
    required this.controller,
    required this.currency,
    required this.label,
    this.validator,
    this.onChanged,
    super.key,
  });

  final TextEditingController controller;
  final Currency currency;
  final String label;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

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
        onChanged: onChanged,
      ),
    );
  }
}
