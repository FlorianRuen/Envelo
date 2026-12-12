import 'package:envelo_core/envelo_core.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

DateTime _asDateTime(CalendarDate date) =>
    DateTime(date.year, date.month, date.day);

String _locale(BuildContext context) =>
    Localizations.localeOf(context).toLanguageTag();

/// A day of the month as it is said after "the" or "le": "5th" in
/// English, "5" in French (#75).
String dayOfMonth(String languageCode, int day) {
  if (languageCode != 'en') return '$day';
  final suffix = switch (day % 100) {
    11 || 12 || 13 => 'th',
    _ => switch (day % 10) {
      1 => 'st',
      2 => 'nd',
      3 => 'rd',
      _ => 'th',
    },
  };
  return '$day$suffix';
}

/// [dayOfMonth] in the app's language.
String formatDayOfMonth(BuildContext context, int day) =>
    dayOfMonth(Localizations.localeOf(context).languageCode, day);

/// "7 déc." / "Dec 7".
String formatShortDate(BuildContext context, CalendarDate date) =>
    DateFormat.MMMd(_locale(context)).format(_asDateTime(date));

/// "lundi 7 décembre" / "Monday, December 7".
String formatLongDate(BuildContext context, CalendarDate date) =>
    DateFormat.MMMMEEEEd(_locale(context)).format(_asDateTime(date));

/// "7 déc. 2026" / "Dec 7, 2026".
String formatDateWithYear(BuildContext context, CalendarDate date) =>
    DateFormat.yMMMd(_locale(context)).format(_asDateTime(date));

/// "décembre" / "December".
String formatMonth(BuildContext context, int month) =>
    DateFormat.MMMM(_locale(context)).format(DateTime(2000, month));

/// "vendredi 11" / "Friday 11".
String formatWeekdayDay(BuildContext context, CalendarDate date) =>
    DateFormat('EEEE d', _locale(context)).format(_asDateTime(date));

/// "décembre 2026" / "December 2026".
String formatMonthYear(BuildContext context, CalendarDate date) =>
    DateFormat.yMMMM(_locale(context)).format(_asDateTime(date));

/// "28 nov. – 27 déc." with the year added when the period is not in the
/// current year.
String formatPeriod(
  BuildContext context,
  BudgetPeriod period, {
  required CalendarDate today,
}) {
  final withYear =
      period.start.year != today.year || period.end.year != today.year;
  final format = withYear ? formatDateWithYear : formatShortDate;
  return '${format(context, period.start)} – ${format(context, period.end)}';
}

/// The period as a title (spec 0004, R8): "December" when it is a calendar
/// month ("December 2025" in another year), its dates otherwise: "28 Nov –
/// 27 Dec". Not [capitalized], the month is as the language writes it in
/// a sentence ("novembre").
String formatPeriodTitle(
  BuildContext context,
  BudgetPeriod period, {
  required CalendarDate today,
  bool capitalized = true,
}) {
  final start = period.start;
  final end = period.end;
  final isMonth =
      start.day == 1 &&
      end.year == start.year &&
      end.month == start.month &&
      end.addDays(1).day == 1;
  if (!isMonth) return formatPeriod(context, period, today: today);
  final date = DateTime(start.year, start.month);
  final name = start.year == today.year
      ? DateFormat.LLLL(_locale(context)).format(date)
      : DateFormat.yMMMM(_locale(context)).format(date);
  if (!capitalized) return name;
  return name.substring(0, 1).toUpperCase() + name.substring(1);
}

/// The period under a bar of a chart (spec 0013, R4): its month, "Dec" /
/// "déc.", for a period starting on the 1st; its first day otherwise,
/// "Nov 25" / "25 nov.".
String formatPeriodShort(BuildContext context, BudgetPeriod period) {
  final start = _asDateTime(period.start);
  return period.start.day == 1
      ? DateFormat.MMM(_locale(context)).format(start)
      : DateFormat.MMMd(_locale(context)).format(start);
}
