/// Currencies Envelo supports. Each has an ISO 4217 code and the number of
/// decimals of its minor unit (cents).
enum Currency {
  eur('EUR', 2),
  usd('USD', 2);

  const Currency(this.code, this.decimals);

  /// ISO 4217 code.
  final String code;

  /// Number of minor-unit digits: 2 for EUR and USD.
  final int decimals;

  /// Minor units in one major unit: 100 for EUR and USD.
  int get minorPerMajor {
    var factor = 1;
    for (var i = 0; i < decimals; i++) {
      factor *= 10;
    }
    return factor;
  }

  /// The currency with ISO code [code]. Throws [ArgumentError] if unknown.
  static Currency fromCode(String code) => Currency.values.firstWhere(
    (currency) => currency.code == code.toUpperCase(),
    orElse: () => throw ArgumentError.value(code, 'code', 'unknown currency'),
  );
}

/// An amount of money, stored as a whole number of minor units (cents).
///
/// Never use `double` for money: 0.1 + 0.2 is not 0.3 in floating point.
final class Money implements Comparable<Money> {
  const Money(this.minor, this.currency);

  const Money.zero(this.currency) : minor = 0;

  /// Amount in minor units: 1250 is 12.50 €.
  final int minor;
  final Currency currency;

  /// Sums [amounts]. All of them must be in [currency].
  static Money sum(Iterable<Money> amounts, Currency currency) =>
      amounts.fold(Money.zero(currency), (total, amount) => total + amount);

  /// Parses an amount typed by a person, in [currency].
  ///
  /// Accepts `12`, `12,5`, `12.50`, `-3`, `1 234,56`, `1,234.56`, `1.234`.
  /// When both `,` and `.` appear, the last one is the decimal separator.
  /// A single separator followed by exactly three digits, more than the
  /// currency has, is read as a thousands separator. Returns `null` for
  /// anything else, including empty input.
  static Money? tryParse(String input, Currency currency) {
    var text = input.replaceAll(RegExp(r"[\s\u00A0\u202F']"), '');
    var negative = false;
    if (text.startsWith('-') || text.startsWith('+')) {
      negative = text.startsWith('-');
      text = text.substring(1);
    }
    if (text.isEmpty || !RegExp(r'^[\d.,]+$').hasMatch(text)) return null;

    final lastComma = text.lastIndexOf(',');
    final lastDot = text.lastIndexOf('.');
    String integerPart;
    var fractionPart = '';

    if (lastComma >= 0 && lastDot >= 0) {
      final decimalIndex = lastComma > lastDot ? lastComma : lastDot;
      integerPart = text
          .substring(0, decimalIndex)
          .replaceAll(RegExp('[.,]'), '');
      fractionPart = text.substring(decimalIndex + 1);
    } else if (lastComma >= 0 || lastDot >= 0) {
      final separator = lastComma >= 0 ? ',' : '.';
      final parts = text.split(separator);
      final last = parts.last;
      if (parts.length > 2) {
        // "1.234.567": only grouping separators.
        if (parts.skip(1).any((group) => group.length != 3)) return null;
        integerPart = parts.join();
      } else if (last.length <= currency.decimals) {
        integerPart = parts.first;
        fractionPart = last;
      } else if (last.length == 3) {
        integerPart = parts.join();
      } else {
        return null;
      }
    } else {
      integerPart = text;
    }

    if (!RegExp(r'^\d*$').hasMatch(integerPart) ||
        !RegExp(r'^\d*$').hasMatch(fractionPart) ||
        (integerPart.isEmpty && fractionPart.isEmpty) ||
        fractionPart.length > currency.decimals ||
        integerPart.length > 13) {
      return null;
    }

    final major = integerPart.isEmpty ? 0 : int.parse(integerPart);
    final minorDigits = fractionPart.padRight(currency.decimals, '0');
    final minorPart = minorDigits.isEmpty ? 0 : int.parse(minorDigits);
    final minor = major * currency.minorPerMajor + minorPart;
    return Money(negative ? -minor : minor, currency);
  }

  bool get isZero => minor == 0;
  bool get isNegative => minor < 0;
  bool get isPositive => minor > 0;

  Money abs() => isNegative ? -this : this;

  Money operator +(Money other) {
    _checkSameCurrency(other);
    return Money(minor + other.minor, currency);
  }

  Money operator -(Money other) {
    _checkSameCurrency(other);
    return Money(minor - other.minor, currency);
  }

  Money operator -() => Money(-minor, currency);

  /// Divides into [parts] and rounds toward zero to the minor unit.
  Money divideTruncated(int parts) {
    if (parts <= 0) throw ArgumentError.value(parts, 'parts', 'must be > 0');
    return Money(minor ~/ parts, currency);
  }

  /// Canonical, locale-independent form: `12.50`, `-0.05`, `1234.00`.
  /// For display, format with the person's locale in the app instead.
  String toDecimalString() {
    final absolute = minor.abs();
    final major = absolute ~/ currency.minorPerMajor;
    final sign = minor < 0 ? '-' : '';
    if (currency.decimals == 0) return '$sign$major';
    final fraction = (absolute % currency.minorPerMajor).toString().padLeft(
      currency.decimals,
      '0',
    );
    return '$sign$major.$fraction';
  }

  void _checkSameCurrency(Money other) {
    if (other.currency != currency) {
      throw ArgumentError(
        'Cannot combine ${currency.code} and ${other.currency.code}',
      );
    }
  }

  @override
  int compareTo(Money other) {
    _checkSameCurrency(other);
    return minor.compareTo(other.minor);
  }

  bool operator <(Money other) => compareTo(other) < 0;
  bool operator <=(Money other) => compareTo(other) <= 0;
  bool operator >(Money other) => compareTo(other) > 0;
  bool operator >=(Money other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) =>
      other is Money && other.minor == minor && other.currency == currency;

  @override
  int get hashCode => Object.hash(minor, currency);

  @override
  String toString() => '${toDecimalString()} ${currency.code}';
}
