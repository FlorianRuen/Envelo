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
}
