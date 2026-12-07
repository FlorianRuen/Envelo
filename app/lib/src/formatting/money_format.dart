import 'package:envelo_core/envelo_core.dart';
import 'package:intl/intl.dart';

/// Formats [money] for display in [localeTag]'s conventions.
///
/// Language and currency are independent: `fr` with USD gives `1 234,56 $US`,
/// `en` with EUR gives `€1,234.56`.
String formatMoney(Money money, String localeTag) {
  final format = NumberFormat.simpleCurrency(
    locale: localeTag,
    name: money.currency.code,
    decimalDigits: money.currency.decimals,
  );
  return format.format(money.minor / money.currency.minorPerMajor);
}
