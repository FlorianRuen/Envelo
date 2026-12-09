// #75: in English, a day of the month is an ordinal ("the 5th").
import 'package:envelo/src/formatting/date_format.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  test('English days of the month are ordinals', () {
    expect(
      [
        1,
        2,
        3,
        4,
        5,
        11,
        12,
        13,
        21,
        22,
        23,
        28,
        31,
      ].map((day) => dayOfMonth('en', day)),
      [
        '1st', '2nd', '3rd', '4th', '5th', '11th', '12th', '13th', //
        '21st', '22nd', '23rd', '28th', '31st',
      ],
    );
  });

  test('French days of the month stay plain numbers', () {
    expect(dayOfMonth('fr', 1), '1');
    expect(dayOfMonth('fr', 5), '5');
  });

  testWidgets('a monthly payment reads "Every month on the 5th"', (
    tester,
  ) async {
    setLargeScreen(tester);
    await pumpApp(tester, plan: samplePlan(), locale: 'en');

    await tester.tap(navItem('Recurring'));
    await settle(tester);

    expect(find.textContaining('Every month on the 5th'), findsOneWidget);
  });
}
