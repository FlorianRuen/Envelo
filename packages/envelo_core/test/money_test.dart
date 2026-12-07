import 'package:envelo_core/envelo_core.dart';
import 'package:test/test.dart';

void main() {
  const eur = Currency.eur;
  Money? parse(String input) => Money.tryParse(input, eur);

  group('Money', () {
    test('adds and subtracts exactly', () {
      const a = Money(10, eur);
      const b = Money(20, eur);
      expect(a + b, const Money(30, eur)); // 0.10 + 0.20 is exactly 0.30.
      expect(a - b, const Money(-10, eur));
      expect(-a, const Money(-10, eur));
    });

    test('refuses to mix currencies', () {
      expect(
        () => const Money(1, eur) + const Money(1, Currency.usd),
        throwsArgumentError,
      );
    });

    test('prints a canonical decimal string', () {
      expect(const Money(1250, eur).toDecimalString(), '12.50');
      expect(const Money(-5, eur).toDecimalString(), '-0.05');
      expect(const Money(123400, eur).toString(), '1234.00 EUR');
    });

    test('divides rounding toward zero', () {
      expect(const Money(1000, eur).divideTruncated(3), const Money(333, eur));
    });

    test('looks up currencies by code', () {
      expect(Currency.fromCode('usd'), Currency.usd);
      expect(() => Currency.fromCode('XYZ'), throwsArgumentError);
    });
  });

  group('Money.tryParse', () {
    test('reads French and English inputs', () {
      expect(parse('12'), const Money(1200, eur));
      expect(parse('12,5'), const Money(1250, eur));
      expect(parse('12.50'), const Money(1250, eur));
      expect(parse(',99'), const Money(99, eur));
      expect(parse('1 234,56'), const Money(123456, eur));
      expect(parse('1\u202F234,56'), const Money(123456, eur));
      expect(parse('1,234.56'), const Money(123456, eur));
      expect(parse('1.234,56'), const Money(123456, eur));
      expect(parse('1.234'), const Money(123400, eur));
      expect(parse('1.234.567'), const Money(123456700, eur));
      expect(parse('-3'), const Money(-300, eur));
    });

    test('rejects what it cannot read safely', () {
      for (final input in [
        '',
        ' ',
        'abc',
        '12,345,6',
        '1,2345',
        '12.5.6',
        '-',
        '1.23.4',
      ]) {
        expect(parse(input), isNull, reason: input);
      }
    });
  });
}
