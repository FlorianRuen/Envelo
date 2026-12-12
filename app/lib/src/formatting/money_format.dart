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
  // French groups thousands with a narrow no-break space (U+202F), which
  // Manrope, the app's typeface, does not have: the fallback font draws it
  // almost without width ("10685,64 €"). A no-break space keeps the gap.
  return format
      .format(money.minor / money.currency.minorPerMajor)
      .replaceAll('\u202F', '\u00A0');
}

/// [formatted], an amount formatted by [formatMoney] in [localeTag], cut
/// around its decimals: `1 245,30 €` gives `1 245`, `,30` and ` €`. The
/// decimals are empty for a currency without them.
({String whole, String decimals, String rest}) splitDecimals(
  String formatted,
  String localeTag,
) {
  final separator = NumberFormat.decimalPattern(localeTag).symbols.DECIMAL_SEP;
  final match = RegExp('${RegExp.escape(separator)}\\d+')
      .allMatches(formatted)
      .lastOrNull;
  if (match == null) return (whole: formatted, decimals: '', rest: '');
  return (
    whole: formatted.substring(0, match.start),
    decimals: match.group(0)!,
    rest: formatted.substring(match.end),
  );
}

/// [money] in a short form for a chart's axis (spec 0013, Edge cases):
/// `12k €` in French, `€12K` in English. Never for an amount people read
/// in full.
String formatMoneyCompact(Money money, String localeTag) {
  final format = NumberFormat.compactSimpleCurrency(
    locale: localeTag,
    name: money.currency.code,
  );
  return format
      .format(money.minor / money.currency.minorPerMajor)
      .replaceAll(' ', ' ');
}
