import 'package:envelo_core/envelo_core.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'money.dart';

/// A key of [AmountKeypad]: a digit, the decimal separator, or delete.
sealed class KeypadKey {
  const KeypadKey();
}

final class DigitKey extends KeypadKey {
  const DigitKey(this.digit);
  final int digit;
}

final class SeparatorKey extends KeypadKey {
  const SeparatorKey();
}

final class DeleteKey extends KeypadKey {
  const DeleteKey();
}

/// The most digits before the decimal separator (spec 0004, R14).
const maxWholeDigits = 9;

/// [typed] after pressing [key]. [typed] is the amount as typed, with a dot
/// as decimal separator whatever the language ("23.4" while typing 23.40):
/// at most [maxWholeDigits] digits before the dot and 2 after it, no
/// leading zero. Keys that would break these rules are ignored.
String keypadInput(String typed, KeypadKey key) {
  final dot = typed.indexOf('.');
  switch (key) {
    case DeleteKey():
      return typed.isEmpty ? typed : typed.substring(0, typed.length - 1);
    case SeparatorKey():
      if (dot >= 0) return typed;
      return typed.isEmpty ? '0.' : '$typed.';
    case DigitKey(:final digit):
      if (dot >= 0) {
        return typed.length - dot - 1 >= 2 ? typed : '$typed$digit';
      }
      if (typed == '0') return '$digit';
      if (typed.length >= maxWholeDigits) return typed;
      if (typed.isEmpty && digit == 0) return '0';
      return '$typed$digit';
  }
}

/// The amount [typed] on the keypad, as money; zero when nothing is typed.
Money keypadAmount(String typed, Currency currency) {
  if (typed.isEmpty) return Money.zero(currency);
  final [whole, ...rest] = typed.split('.');
  final cents = (rest.isEmpty ? '' : rest.single).padRight(2, '0');
  return Money(int.parse(whole) * 100 + int.parse(cents), currency);
}

/// The text to put on the keypad for an existing [amount]: "23.4" for
/// 23.40, "12" for 12.00.
String keypadText(Money amount) {
  final minor = amount.abs().minor;
  final whole = minor ~/ 100;
  final cents = minor % 100;
  if (cents == 0) return '$whole';
  final decimals = cents.toString().padLeft(2, '0');
  return '$whole.${decimals.endsWith('0') ? decimals[0] : decimals}';
}

/// Digits, the language's decimal separator and delete, in the app rather
/// than the system keyboard (spec 0004, R14). Keys are at least 48 high at
/// any text size; screen readers read their digit, and "Delete".
class AmountKeypad extends StatelessWidget {
  const AmountKeypad({required this.onKey, super.key});

  final ValueChanged<KeypadKey> onKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final separator = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    ).symbols.DECIMAL_SEP;
    Widget digit(int d) => _Key(label: '$d', onTap: () => onKey(DigitKey(d)));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in [
          [1, 2, 3],
          [4, 5, 6],
          [7, 8, 9],
        ])
          Row(children: [for (final d in row) Expanded(child: digit(d))]),
        Row(
          children: [
            Expanded(
              child: _Key(
                label: separator,
                onTap: () => onKey(const SeparatorKey()),
              ),
            ),
            Expanded(child: digit(0)),
            Expanded(
              child: _Key(
                icon: Icons.backspace_rounded,
                label: l10n.keypadDelete,
                onTap: () => onKey(const DeleteKey()),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onTap, this.icon});

  final String label;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Semantics(
            label: label,
            button: true,
            excludeSemantics: true,
            child: SizedBox(
              height: 54,
              child: Center(
                child: icon != null
                    ? Icon(icon, color: theme.colorScheme.onSurface)
                    // Digits keep their size: the keys do not grow, and
                    // a digit stays readable at the normal size.
                    : MediaQuery.withNoTextScaling(
                        child: Text(
                          label,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Keys of a hardware keyboard (desktop, tablet with a keyboard) as keypad
/// keys: digits, numpad digits, "." and ",", backspace. `null` for others.
KeypadKey? keypadKeyOf(KeyEvent event) {
  if (event is KeyUpEvent) return null;
  final key = event.logicalKey;
  if (key == LogicalKeyboardKey.backspace) return const DeleteKey();
  if (key == LogicalKeyboardKey.period ||
      key == LogicalKeyboardKey.comma ||
      key == LogicalKeyboardKey.numpadDecimal ||
      key == LogicalKeyboardKey.numpadComma) {
    return const SeparatorKey();
  }
  final character = event.character;
  if (character != null && RegExp(r'^\d$').hasMatch(character)) {
    return DigitKey(int.parse(character));
  }
  return null;
}

/// The amount as typed, very large: "23,4 €" while typing 23.40, the
/// cents and the currency half size, the currency muted (spec 0004, R5,
/// R14). "0" in the muted colour before anything is typed. It shrinks to
/// stay on one line.
class TypedAmount extends StatelessWidget {
  const TypedAmount({
    required this.typed,
    required this.currency,
    this.size = 64,
    super.key,
  });

  final String typed;
  final Currency currency;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final format = NumberFormat.decimalPattern(locale);
    final empty = typed.isEmpty;
    final [whole, ...rest] = (empty ? '0' : typed).split('.');
    final grouped = format
        .format(int.parse(whole))
        // Manrope has no narrow no-break space (see formatMoney).
        .replaceAll(' ', ' ');
    final decimals = rest.isEmpty
        ? ''
        : '${format.symbols.DECIMAL_SEP}${rest.single}';
    final symbol = currencySymbol(context, currency);
    final first = currencyFirst(context, currency);

    final muted = theme.colorScheme.onSurfaceVariant;
    final big = theme.textTheme.displaySmall!.copyWith(
      fontSize: size,
      letterSpacing: -size / 40,
      color: empty ? muted : null,
    );
    final small = big.copyWith(
      fontSize: size / 2,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    );
    final symbolStyle = small.copyWith(color: muted);

    return Semantics(
      label: l10n.amount,
      value: money(context, keypadAmount(typed, currency)),
      liveRegion: true,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text.rich(
          TextSpan(
            children: [
              if (first) TextSpan(text: symbol, style: symbolStyle),
              TextSpan(text: grouped, style: big),
              TextSpan(text: decimals, style: small),
              if (!first) TextSpan(text: ' $symbol', style: symbolStyle),
            ],
          ),
          maxLines: 1,
        ),
      ),
    );
  }
}
