import 'package:envelo_core/envelo_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'money.dart';

/// The amount being typed, large and centred, with the numeric keypad and
/// the currency where the language puts it (spec 0002, R15): `23,40 €` in
/// French, `€23.40` in English. Accepts both `12,50` and `12.50`; use
/// [Money.tryParse] on its text.
class AmountInput extends StatelessWidget {
  const AmountInput({
    required this.controller,
    required this.currency,
    this.autofocus = false,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.semanticsLabel,
    super.key,
  });

  final TextEditingController controller;
  final Currency currency;
  final bool autofocus;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// What the field is, for screen readers ("Amount").
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.displaySmall!;
    final symbol = currencySymbol(context, currency);
    final first = currencyFirst(context, currency);
    final symbolStyle = style.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final field = TextFormField(
      controller: controller,
      autofocus: autofocus,
      textAlign: TextAlign.center,
      style: style,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,\s]'))],
      textInputAction: TextInputAction.done,
      onFieldSubmitted: onSubmitted,
      onChanged: onChanged,
      validator: validator,
      decoration: InputDecoration(
        hintText: '0',
        hintStyle: symbolStyle,
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
        contentPadding: EdgeInsets.zero,
        isDense: true,
        errorMaxLines: 2,
      ),
    );
    final symbolText = Text(symbol, style: symbolStyle);
    // The currency is always shown, typed amount or not: it sits beside
    // the field, which grows with the amount.
    return Semantics(
      label: semanticsLabel,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          if (first) symbolText,
          Flexible(child: IntrinsicWidth(child: field)),
          if (!first) ...[const SizedBox(width: 8), symbolText],
        ],
      ),
    );
  }
}
