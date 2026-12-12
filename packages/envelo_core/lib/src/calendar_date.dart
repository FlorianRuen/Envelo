/// A day in the calendar, without time of day or time zone.
///
/// Budget periods, transactions and due dates are all plain days. Using
/// [DateTime] for them invites bugs around midnight, time zones and daylight
/// saving changes, so the domain uses this type instead.
final class CalendarDate implements Comparable<CalendarDate> {
  /// Creates a date. Throws [ArgumentError] if the date does not exist.
  CalendarDate(this.year, this.month, this.day) {
    if (month < 1 || month > 12) {
      throw ArgumentError.value(month, 'month', 'must be between 1 and 12');
    }
    if (day < 1 || day > daysInMonth(year, month)) {
      throw ArgumentError.value(day, 'day', 'does not exist in $year-$month');
    }
  }

  /// Creates a date, normalising [month] (13 is January of the next year,
  /// 0 is December of the previous one) and clamping [day] to the last day of
  /// that month: `clamped(2027, 2, 31)` is 2027-02-28.
  factory CalendarDate.clamped(int year, int month, int day) {
    final monthIndex = month - 1;
    final normalizedMonth = monthIndex % 12 + 1; // Dart's % is never negative.
    final normalizedYear = year + (monthIndex - (monthIndex % 12)) ~/ 12;
    final lastDay = daysInMonth(normalizedYear, normalizedMonth);
    return CalendarDate(
      normalizedYear,
      normalizedMonth,
      day < 1 ? 1 : (day > lastDay ? lastDay : day),
    );
  }

  /// The local calendar day of [dateTime].
  factory CalendarDate.fromDateTime(DateTime dateTime) =>
      CalendarDate(dateTime.year, dateTime.month, dateTime.day);

  /// Today, in the device's local time zone.
  factory CalendarDate.today() => CalendarDate.fromDateTime(DateTime.now());

  /// Parses an ISO 8601 date such as `2026-12-07`.
  factory CalendarDate.parse(String iso) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(iso);
    if (match == null) {
      throw FormatException('Expected an ISO date (YYYY-MM-DD)', iso);
    }
    return CalendarDate(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  final int year;
  final int month;
  final int day;

  /// Number of days in [month] of [year].
  static int daysInMonth(int year, int month) =>
      DateTime.utc(year, month + 1, 0).day;

  // UTC has no daylight saving, so day arithmetic on it is exact.
  DateTime get _utc => DateTime.utc(year, month, day);

  CalendarDate addDays(int days) =>
      CalendarDate.fromDateTime(_utc.add(Duration(days: days)));

  /// The day of the week, from 1 for Monday to 7 for Sunday, as
  /// [DateTime.weekday].
  int get weekday => _utc.weekday;

  /// Adds months, clamping the day: Jan 31 + 1 month is Feb 28 (or 29).
  CalendarDate addMonths(int months) =>
      CalendarDate.clamped(year, month + months, day);

  /// Whole days from this date to [other]; negative if [other] is earlier.
  int daysUntil(CalendarDate other) => other._utc.difference(_utc).inDays;

  bool isBefore(CalendarDate other) => compareTo(other) < 0;
  bool isAfter(CalendarDate other) => compareTo(other) > 0;
  bool operator <(CalendarDate other) => compareTo(other) < 0;
  bool operator <=(CalendarDate other) => compareTo(other) <= 0;
  bool operator >(CalendarDate other) => compareTo(other) > 0;
  bool operator >=(CalendarDate other) => compareTo(other) >= 0;

  @override
  int compareTo(CalendarDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is CalendarDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  /// ISO 8601 form, e.g. `2026-12-07`.
  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}
