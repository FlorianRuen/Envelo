import 'package:envelo/src/formatting/money_format.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:flutter_test/flutter_test.dart';

/// Replaces the narrow/regular no-break spaces intl uses with plain spaces.
String plain(String text) => text.replaceAll(RegExp('[\u00A0\u202F]'), ' ');

void main() {
  test('language and currency are independent', () {
    const amount = Money(123456, Currency.eur);
    expect(plain(formatMoney(amount, 'fr')), '1 234,56 €');
    expect(formatMoney(amount, 'en'), '€1,234.56');
    expect(
      plain(formatMoney(const Money(123456, Currency.usd), 'fr')),
      contains('1 234,56'),
    );
    expect(formatMoney(const Money(-500, Currency.usd), 'en'), '-\$5.00');
  });

  test('French amounts use no-break spaces the typeface has', () {
    // Manrope has no narrow no-break space (U+202F).
    final text = formatMoney(const Money(1068564, Currency.eur), 'fr');
    expect(text, '10\u00A0685,64\u00A0€');
    expect(text, isNot(contains('\u202F')));
  });

  test('splitDecimals cuts around the decimals', () {
    expect(splitDecimals('1\u00A0245,30\u00A0€', 'fr'), (
      whole: '1\u00A0245',
      decimals: ',30',
      rest: '\u00A0€',
    ));
    expect(splitDecimals('€1,245.30', 'en'), (
      whole: '€1,245',
      decimals: '.30',
      rest: '',
    ));
    expect(splitDecimals('-\$5.00', 'en'), (
      whole: '-\$5',
      decimals: '.00',
      rest: '',
    ));
    expect(splitDecimals('¥1,245', 'en'), (
      whole: '¥1,245',
      decimals: '',
      rest: '',
    ));
  });
}
