import 'package:envelo_core/envelo_core.dart';
import 'package:test/test.dart';

void main() {
  const eur = Currency.eur;
  Money euros(num value) => Money((value * 100).round(), eur);

  group('suggestedAllocation (spec 0003, R4)', () {
    test("the spec's example: 2,400 € of income", () {
      final income = euros(2400);
      const shares = {
        'Rent': (30, 720),
        'Groceries': (12, 290), // 288 €
        'Transport': (8, 190), // 192 €
        'Outings': (6, 140), // 144 €
        'Energy': (4, 100), // 96 €
        'Internet & phone': (3, 70), // 72 €
        'Subscriptions': (2, 50), // 48 €
        'Health': (2, 50),
        'Savings': (10, 240),
      };
      for (final MapEntry(key: name, value: (percent, expected))
          in shares.entries) {
        expect(
          suggestedAllocation(income, percent),
          euros(expected),
          reason: name,
        );
      }
      final allocated = Money.sum(
        shares.values.map((s) => suggestedAllocation(income, s.$1)),
        eur,
      );
      expect(allocated, euros(1850));
      expect(income - allocated, euros(550));
    });

    test('rounds to the nearest 10, halves up', () {
      expect(suggestedAllocation(euros(250), 2), euros(10)); // 5 €
      expect(suggestedAllocation(euros(240), 2), euros(0)); // 4.80 €
      expect(suggestedAllocation(euros(1250), 2), euros(30)); // 25 €
    });

    test('an income with cents', () {
      // 12 % of 1,999.99 € is 239.9988 €.
      expect(suggestedAllocation(euros(1999.99), 12), euros(240));
    });

    test('a very large income', () {
      expect(suggestedAllocation(euros(1000000), 30), euros(300000));
      expect(suggestedAllocation(euros(1000000), 3), euros(30000));
    });

    test(r'in dollars, the step is 10 $', () {
      const income = Money(240000, Currency.usd);
      expect(suggestedAllocation(income, 12), const Money(29000, Currency.usd));
    });

    test('no income, no suggestion', () {
      expect(suggestedAllocation(Money.zero(eur), 30), Money.zero(eur));
      expect(suggestedAllocation(euros(-100), 30), Money.zero(eur));
    });

    test('a share outside 0 to 100 % is refused', () {
      expect(() => suggestedAllocation(euros(100), 101), throwsRangeError);
      expect(() => suggestedAllocation(euros(100), -1), throwsRangeError);
    });
  });
}
