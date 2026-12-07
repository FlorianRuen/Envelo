import 'package:envelo_core/envelo_core.dart';
import 'package:test/test.dart';

CalendarDate d(String iso) => CalendarDate.parse(iso);

void main() {
  group('CalendarDate', () {
    test('rejects dates that do not exist', () {
      expect(() => CalendarDate(2027, 2, 29), throwsArgumentError);
      expect(() => CalendarDate(2026, 13, 1), throwsArgumentError);
      expect(CalendarDate(2028, 2, 29), d('2028-02-29'));
    });

    test('clamped normalises months and clamps days', () {
      expect(CalendarDate.clamped(2027, 2, 31), d('2027-02-28'));
      expect(CalendarDate.clamped(2028, 2, 31), d('2028-02-29'));
      expect(CalendarDate.clamped(2026, 13, 5), d('2027-01-05'));
      expect(CalendarDate.clamped(2026, 0, 31), d('2025-12-31'));
      expect(CalendarDate.clamped(2026, -11, 1), d('2025-01-01'));
    });

    test('day arithmetic crosses months, years and DST changes', () {
      expect(d('2026-12-31').addDays(1), d('2027-01-01'));
      expect(d('2026-03-29').addDays(1), d('2026-03-30')); // DST in Europe.
      expect(d('2026-03-01').addDays(-1), d('2026-02-28'));
      expect(d('2026-01-01').daysUntil(d('2027-01-01')), 365);
      expect(d('2026-01-31').addMonths(1), d('2026-02-28'));
    });

    test('compares and prints as ISO', () {
      expect(d('2026-12-07') < d('2026-12-08'), isTrue);
      expect(d('2026-12-07').compareTo(d('2026-12-07')), 0);
      expect(d('2026-01-05').toString(), '2026-01-05');
      expect(() => CalendarDate.parse('07/12/2026'), throwsFormatException);
    });
  });
}
