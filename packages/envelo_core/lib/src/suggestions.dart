import 'money.dart';

/// What to suggest for an envelope taking [percent] % of [income], rounded
/// to the nearest 10 of the currency (10 €, 10 $), halves up (spec 0003,
/// R4 and Q3).
///
/// 12 % of 2,400 € is 288 €: the suggestion is 290 €. No income suggests
/// nothing.
Money suggestedAllocation(Money income, int percent) {
  RangeError.checkValueInInterval(percent, 0, 100, 'percent');
  if (income.minor <= 0) return Money.zero(income.currency);
  // In hundredths of a minor unit, to stay in whole numbers.
  final share = income.minor * percent;
  final step = 10 * income.currency.minorPerMajor * 100;
  final rounded = (share + step ~/ 2) ~/ step * step;
  return Money(rounded ~/ 100, income.currency);
}
