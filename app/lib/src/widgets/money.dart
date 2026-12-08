import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../formatting/money_format.dart';

/// Formats [money] in the interface language.
String money(BuildContext context, Money money) =>
    formatMoney(money, Localizations.localeOf(context).toLanguageTag());

/// The symbol of [currency] in the interface language: `€`, `$`, `$US`.
String currencySymbol(BuildContext context, Currency currency) => money(
  context,
  Money.zero(currency),
).replaceAll(RegExp(r'[\d\s.,\u00A0\u202F-]'), '');

/// Whether the interface language writes the currency before the amount
/// (`€12.00` in English) rather than after (`12,00 €` in French).
bool currencyFirst(BuildContext context, Currency currency) =>
    !money(context, Money.zero(currency)).startsWith(RegExp(r'\d'));

/// A text field for an amount, accepting French and English styles
/// (`12,50`, `12.50`). Use [Money.tryParse] on its text.
class AmountField extends StatelessWidget {
  const AmountField({
    required this.controller,
    required this.currency,
    this.label,
    this.autofocus = false,
    this.validator,
    this.onChanged,
    this.textInputAction,
    this.onSubmitted,
    this.dense = false,
    super.key,
  });

  final TextEditingController controller;
  final Currency currency;
  final String? label;
  final bool autofocus;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final symbol = currencySymbol(context, currency);
    return TextFormField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,\s]'))],
      textInputAction: textInputAction,
      onFieldSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        suffixText: symbol,
        isDense: dense,
      ),
      validator: validator,
      onChanged: onChanged,
    );
  }
}

/// Text for a [Money] input controller: `12.5` → `12,50` in French.
String amountInputText(BuildContext context, Money? value) {
  if (value == null || value.isZero) return '';
  final decimal = value.abs().toDecimalString();
  final separator = Localizations.localeOf(context).languageCode == 'fr'
      ? ','
      : '.';
  final trimmed = decimal.endsWith('.00')
      ? decimal.substring(0, decimal.length - 3)
      : decimal;
  return trimmed.replaceAll('.', separator);
}
