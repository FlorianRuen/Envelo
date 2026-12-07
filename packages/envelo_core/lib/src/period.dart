import 'calendar_date.dart';

/// One budget period: from [start] to [end], both days included.
///
/// When a new period starts, every envelope keeps its allocation and its
/// spent amount starts again from zero, because spending is the sum of the
/// transactions dated inside the period.
final class BudgetPeriod {
  BudgetPeriod(this.start, this.end) {
    if (end < start) {
      throw ArgumentError('Period ends ($end) before it starts ($start)');
    }
  }

  final CalendarDate start;

  /// Last day of the period, included.
  final CalendarDate end;

  bool contains(CalendarDate date) => date >= start && date <= end;

  int get lengthInDays => start.daysUntil(end) + 1;

  /// Days left from [today] to the end of the period, [today] included.
  /// 0 once the period is over; the full length if it has not started.
  int daysRemaining(CalendarDate today) {
    if (today > end) return 0;
    if (today < start) return lengthInDays;
    return today.daysUntil(end) + 1;
  }

  @override
  bool operator ==(Object other) =>
      other is BudgetPeriod && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => '$start..$end';
}

/// When budget periods begin: on [startDay] of every month.
///
/// `PeriodRule(1)` is the calendar month. `PeriodRule(28)` runs from the 28th
/// to the 27th of the next month, for people paid on the 28th. A day that
/// does not exist in a month (29, 30, 31) falls back to that month's last day.
final class PeriodRule {
  PeriodRule(this.startDay) {
    if (startDay < 1 || startDay > 31) {
      throw ArgumentError.value(startDay, 'startDay', 'must be 1 to 31');
    }
  }

  static final PeriodRule firstOfMonth = PeriodRule(1);

  final int startDay;

  /// The day a period starts in [month] of [year].
  CalendarDate startIn(int year, int month) =>
      CalendarDate.clamped(year, month, startDay);

  /// The period that [date] belongs to.
  BudgetPeriod periodContaining(CalendarDate date) {
    var start = startIn(date.year, date.month);
    if (date < start) start = startIn(date.year, date.month - 1);
    final nextStart = startIn(start.year, start.month + 1);
    return BudgetPeriod(start, nextStart.addDays(-1));
  }

  BudgetPeriod next(BudgetPeriod period) =>
      periodContaining(period.end.addDays(1));

  BudgetPeriod previous(BudgetPeriod period) =>
      periodContaining(period.start.addDays(-1));

  @override
  bool operator ==(Object other) =>
      other is PeriodRule && other.startDay == startDay;

  @override
  int get hashCode => startDay.hashCode;

  @override
  String toString() => 'PeriodRule(startDay: $startDay)';
}
