import 'package:envelo_core/envelo_core.dart';
import 'package:test/test.dart';

CalendarDate d(String iso) => CalendarDate.parse(iso);
BudgetPeriod p(String start, String end) => BudgetPeriod(d(start), d(end));

void main() {
  group('PeriodRule', () {
    test('first of the month gives calendar months', () {
      final rule = PeriodRule.firstOfMonth;
      expect(
        rule.periodContaining(d('2026-12-07')),
        p('2026-12-01', '2026-12-31'),
      );
      expect(
        rule.periodContaining(d('2027-02-28')),
        p('2027-02-01', '2027-02-28'),
      );
    });

    test('pay day on the 28th runs to the 27th of the next month', () {
      final rule = PeriodRule(28);
      expect(
        rule.periodContaining(d('2026-12-07')),
        p('2026-11-28', '2026-12-27'),
      );
      expect(
        rule.periodContaining(d('2026-12-28')),
        p('2026-12-28', '2027-01-27'),
      );
      expect(
        rule.periodContaining(d('2026-12-27')),
        p('2026-11-28', '2026-12-27'),
      );
    });

    test('day 31 falls back to the last day of short months', () {
      final rule = PeriodRule(31);
      expect(
        rule.periodContaining(d('2027-02-28')),
        p('2027-02-28', '2027-03-30'),
      );
      expect(
        rule.periodContaining(d('2027-03-30')),
        p('2027-02-28', '2027-03-30'),
      );
      expect(
        rule.periodContaining(d('2027-03-31')),
        p('2027-03-31', '2027-04-29'),
      );
      expect(
        rule.periodContaining(d('2027-01-15')),
        p('2026-12-31', '2027-01-30'),
      );
    });

    test('periods follow each other without gaps or overlaps', () {
      for (final startDay in [1, 5, 15, 28, 29, 30, 31]) {
        final rule = PeriodRule(startDay);
        var period = rule.periodContaining(d('2026-01-01'));
        for (var i = 0; i < 40; i++) {
          final next = rule.next(period);
          expect(next.start, period.end.addDays(1), reason: 'day $startDay');
          expect(rule.previous(next), period, reason: 'day $startDay');
          period = next;
        }
      }
    });

    test('every day belongs to the period computed for it', () {
      final rule = PeriodRule(30);
      for (
        var date = d('2026-01-01');
        date < d('2028-12-31');
        date = date.addDays(1)
      ) {
        expect(
          rule.periodContaining(date).contains(date),
          isTrue,
          reason: '$date',
        );
      }
    });

    test('rejects invalid start days', () {
      expect(() => PeriodRule(0), throwsArgumentError);
      expect(() => PeriodRule(32), throwsArgumentError);
    });
  });

  group('BudgetPeriod', () {
    final period = p('2026-12-01', '2026-12-31');

    test('counts remaining days, today included', () {
      expect(period.lengthInDays, 31);
      expect(period.daysRemaining(d('2026-12-31')), 1);
      expect(period.daysRemaining(d('2026-12-07')), 25);
      expect(period.daysRemaining(d('2027-01-01')), 0);
      expect(period.daysRemaining(d('2026-11-01')), 31);
    });
  });
}
