import 'package:envelo_core/envelo_core.dart';

/// The decimal mark of an amount column (spec 0009, R7). Decided per
/// column: one BoursoBank file writes its amounts with a comma and its
/// balances with a point.
enum DecimalMark { comma, point }

/// The decimal mark most [cells] use, or null when no cell has decimals.
DecimalMark? detectDecimalMark(Iterable<String> cells) {
  var comma = 0;
  var point = 0;
  for (final raw in cells) {
    final cell = _compact(raw);
    final lastComma = cell.lastIndexOf(',');
    final lastPoint = cell.lastIndexOf('.');
    if (lastComma < 0 && lastPoint < 0) continue;
    if (lastComma >= 0 && lastPoint >= 0) {
      lastComma > lastPoint ? comma++ : point++;
      continue;
    }
    final index = lastComma >= 0 ? lastComma : lastPoint;
    final decimals = cell.length - index - 1;
    // "1.234" alone is a thousands separator, not three decimals.
    if (decimals < 1 || decimals > 2) continue;
    lastComma >= 0 ? comma++ : point++;
  }
  if (comma == 0 && point == 0) return null;
  return comma >= point ? DecimalMark.comma : DecimalMark.point;
}

/// The amount in [cell], in minor units of [currency], or null when the
/// cell holds no amount. Thousands may be separated by a space, a
/// non-breaking space, an apostrophe, or the mark that is not [mark].
/// A sign may lead or trail; parentheses mean a negative amount.
Money? parseAmount(String cell, DecimalMark? mark, Currency currency) {
  var text = _compact(cell)
      .replaceAll(RegExp(r'(EUR|USD|€|\$)', caseSensitive: false), '');
  if (text.isEmpty) return null;
  var negative = false;
  if (text.startsWith('(') && text.endsWith(')')) {
    negative = true;
    text = text.substring(1, text.length - 1);
  }
  if (text.startsWith('-') || text.startsWith('+')) {
    negative = negative || text.startsWith('-');
    text = text.substring(1);
  } else if (text.endsWith('-') || text.endsWith('+')) {
    negative = negative || text.endsWith('-');
    text = text.substring(0, text.length - 1);
  }
  final decimal = mark ?? detectDecimalMark([text]) ?? DecimalMark.comma;
  final (markChar, thousands) = decimal == DecimalMark.comma
      ? (',', '.')
      : ('.', ',');
  text = text.replaceAll(thousands, '');
  final parts = text.split(markChar);
  if (parts.length > 2) return null;
  final whole = parts[0].isEmpty && parts.length == 2 ? '0' : parts[0];
  var fraction = parts.length == 2 ? parts[1] : '';
  if (!RegExp(r'^\d+$').hasMatch(whole) ||
      !RegExp(r'^\d*$').hasMatch(fraction)) {
    return null;
  }
  if (fraction.length > currency.decimals) {
    // Only trailing zeros may go: "12.500" is 12.50.
    if (int.parse(fraction.substring(currency.decimals)) != 0) return null;
    fraction = fraction.substring(0, currency.decimals);
  }
  fraction = fraction.padRight(currency.decimals, '0');
  final minor =
      int.parse(whole) * currency.minorPerMajor +
      (fraction.isEmpty ? 0 : int.parse(fraction));
  return Money(negative ? -minor : minor, currency);
}

String _compact(String cell) => cell.trim().replaceAll(RegExp(r"[\s  ']"), '');

/// How the day and the month are ordered in a file's dates (R7).
enum DateOrder { dayFirst, monthFirst }

/// A date cell split into numbers, or null when it is not a date.
/// `yyyy-mm-dd` is never ambiguous; `a/b/yyyy`, `a-b-yyyy`, `a.b.yyyy`
/// and two-digit years depend on the [DateOrder].
final class DateCell {
  const DateCell._(this.first, this.second, this.year, {required this.iso});

  static DateCell? parse(String cell) {
    // A time after the date, as some exports add, is ignored.
    final text = cell.trim().split(RegExp(r'[ T]')).first;
    final iso = RegExp(r'^(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})$')
        .firstMatch(text);
    if (iso != null) {
      return DateCell._(
        int.parse(iso.group(2)!),
        int.parse(iso.group(3)!),
        int.parse(iso.group(1)!),
        iso: true,
      );
    }
    final other = RegExp(r'^(\d{1,2})[-/.](\d{1,2})[-/.](\d{2}|\d{4})$')
        .firstMatch(text);
    if (other == null) return null;
    final year = int.parse(other.group(3)!);
    return DateCell._(
      int.parse(other.group(1)!),
      int.parse(other.group(2)!),
      other.group(3)!.length == 2 ? 2000 + year : year,
      iso: false,
    );
  }

  /// For an ISO date, the month and the day; otherwise the first and the
  /// second number.
  final int first;
  final int second;
  final int year;
  final bool iso;

  CalendarDate? date(DateOrder order) {
    final (day, month) = iso || order == DateOrder.monthFirst
        ? (second, first)
        : (first, second);
    if (month < 1 || month > 12) return null;
    if (day < 1 || day > CalendarDate.daysInMonth(year, month)) return null;
    return CalendarDate(year, month, day);
  }
}

/// The outcome of [detectDateOrder].
final class DateOrderGuess {
  const DateOrderGuess(this.order, {required this.certain});

  final DateOrder order;

  /// False when both orders fit the file: the person confirms (R7, R8).
  final bool certain;
}

/// Decides, for a whole file, whether its dates are day first or month
/// first (R7): a number over 12 decides; otherwise the order under which
/// the dates, in the order of the rows, form one range of a few months.
/// Null when no order fits every date.
DateOrderGuess? detectDateOrder(List<DateCell> cells) {
  if (cells.isEmpty) return null;
  if (cells.every((c) => c.iso)) {
    return const DateOrderGuess(DateOrder.dayFirst, certain: true);
  }
  final fits = [
    for (final order in DateOrder.values)
      if (cells.every((c) => c.date(order) != null)) order,
  ];
  if (fits.isEmpty) return null;
  if (fits.length == 1) return DateOrderGuess(fits.single, certain: true);
  final contiguous = [
    for (final order in fits)
      if (_contiguous([for (final c in cells) c.date(order)!])) order,
  ];
  if (contiguous.length == 1) {
    return DateOrderGuess(contiguous.single, certain: true);
  }
  return const DateOrderGuess(DateOrder.dayFirst, certain: false);
}

/// True when [dates] go one way (oldest or newest first, equal dates
/// allowed) and span at most about three months: a bank export of two or
/// three months.
bool _contiguous(List<CalendarDate> dates) {
  if (dates.length < 2) return true;
  var up = true;
  var down = true;
  for (var i = 1; i < dates.length; i++) {
    if (dates[i] < dates[i - 1]) up = false;
    if (dates[i] > dates[i - 1]) down = false;
  }
  if (!up && !down) return false;
  final first = dates.first;
  final last = dates.last;
  return (first.daysUntil(last)).abs() <= 100;
}
