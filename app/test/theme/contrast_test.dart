// Spec 0002, R11 and AC2: every text and icon colour of the themes meets
// WCAG 2.1 AA contrast on the backgrounds it is used on, in light and dark.
import 'package:envelo/src/theme/app_theme.dart';
import 'package:envelo/src/theme/envelope_palette.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// WCAG 2.1 contrast ratio, from 1 to 21.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (light, dark) = la > lb ? (la, lb) : (lb, la);
  return (light + 0.05) / (dark + 0.05);
}

const text = 4.5;
const largeTextAndIcons = 3.0;

void main() {
  for (final theme in [AppTheme.light(), AppTheme.dark()]) {
    final c = theme.colorScheme;
    final budget = theme.extension<BudgetColors>()!;
    final name = theme.brightness.name;

    void check(String what, Color fg, Color bg, double minimum) {
      final ratio = contrast(fg, bg);
      expect(
        ratio,
        greaterThanOrEqualTo(minimum),
        reason: '$name: $what is ${ratio.toStringAsFixed(2)}:1',
      );
    }

    // Backgrounds text sits on: the screen, cards and sheets, fields
    // (their label turns to the accent when focused).
    final backgrounds = {
      'surface': c.surface,
      'card': c.surfaceContainerLow,
      'field': c.surfaceContainerHigh,
    };

    group('$name theme', () {
      test('text on surfaces', () {
        for (final MapEntry(key: bgName, value: bg) in backgrounds.entries) {
          check('onSurface on $bgName', c.onSurface, bg, text);
          check('onSurfaceVariant on $bgName', c.onSurfaceVariant, bg, text);
        }
      });

      test('accent', () {
        check('onPrimary on primary', c.onPrimary, c.primary, text);
        for (final MapEntry(key: bgName, value: bg) in backgrounds.entries) {
          check('primary on $bgName', c.primary, bg, text);
        }
        check(
          'onPrimaryContainer on primaryContainer',
          c.onPrimaryContainer,
          c.primaryContainer,
          text,
        );
        check(
          'onSecondaryContainer on secondaryContainer',
          c.onSecondaryContainer,
          c.secondaryContainer,
          text,
        );
      });

      test('errors', () {
        check('onError on error', c.onError, c.error, text);
        check(
          'onErrorContainer on errorContainer',
          c.onErrorContainer,
          c.errorContainer,
          text,
        );
        // Error messages, under fields, on the screen or a card.
        check('error on surface', c.error, c.surface, text);
        check('error on card', c.error, c.surfaceContainerLow, text);
      });

      test('status colours (R9)', () {
        final statuses = {
          'on track': budget.onTrack,
          'near limit': budget.nearLimit,
          'overspent': budget.overspent,
        };
        for (final MapEntry(key: status, value: color) in statuses.entries) {
          // Status words and amounts, on the screen and on cards.
          check('$status on surface', color, c.surface, text);
          check('$status on card', color, c.surfaceContainerLow, text);
          // Progress bars, on their track.
          check(
            '$status bar on its track',
            color,
            c.surfaceContainerHighest,
            largeTextAndIcons,
          );
          // Status pills of the envelope tiles (spec 0004, R11): the word
          // on a tint of its colour, on a card.
          final tint = Color.alphaBlend(
            color.withValues(
              alpha: theme.brightness == Brightness.dark ? 0.18 : 0.12,
            ),
            c.surfaceContainerLow,
          );
          check('$status on its pill', color, tint, text);
        }
      });

      test('spec 0004: pills, the floating bar', () {
        // A chosen chip or segment is inverted (R3).
        check('surface on onSurface', c.surface, c.onSurface, text);
        // The "days left" pill on the main tile.
        check(
          'onSurface on surfaceContainer',
          c.onSurface,
          c.surfaceContainer,
          text,
        );
        // The floating bar: on a card colour in light, a step lighter in
        // dark; the current icon on its pill.
        final bar = theme.brightness == Brightness.dark
            ? c.surfaceContainer
            : c.surfaceContainerLow;
        final current = theme.brightness == Brightness.dark
            ? c.surfaceContainerHighest
            : c.surfaceContainer;
        check('icons on the bar', c.onSurfaceVariant, bar, largeTextAndIcons);
        check(
          'current icon on its pill',
          c.onSurface,
          current,
          largeTextAndIcons,
        );
        // Icons on their disc in Settings, days with transactions in the
        // strip of Transactions (spec 0004, R23, R25).
        final disc = theme.brightness == Brightness.dark
            ? c.surfaceContainerHigh
            : c.surfaceContainer;
        check('onSurface on a disc', c.onSurface, disc, text);
        check(
          'onPrimary on the "+" button',
          c.onPrimary,
          c.primary,
          largeTextAndIcons,
        );
      });

      test('envelope colours (R10): icon on its tinted disc', () {
        for (final entry in envelopePalette) {
          final color = entry.on(theme.brightness);
          final hex = entry.stored.toRadixString(16);
          for (final MapEntry(key: bgName, value: bg) in backgrounds.entries) {
            final disc = Color.alphaBlend(color.withValues(alpha: 0.16), bg);
            check(
              'envelope $hex on its disc on $bgName',
              color,
              disc,
              largeTextAndIcons,
            );
            check('envelope $hex on $bgName', color, bg, largeTextAndIcons);
          }
        }
      });
    });
  }

  test('the palette keeps the stored values of phase 1', () {
    expect(
      [for (final color in envelopePalette.take(11)) color.stored],
      [
        0xFF1F7A68, 0xFF2E7D32, 0xFF0277BD, 0xFF3949AB, 0xFF6A1B9A, //
        0xFFAD1457, 0xFFC62828, 0xFFEF6C00, 0xFFF9A825, 0xFF6D4C41,
        0xFF546E7A,
      ],
    );
  });

  test('a colour outside the palette is shown as the nearest one', () {
    // Material's amber and green 700, which are not in the palette.
    expect(envelopePaletteColor(0xFFFFC107).stored, 0xFFF9A825);
    expect(envelopePaletteColor(0xFF388E3C).stored, 0xFF2E7D32);
    expect(envelopePaletteColor(0xFF0277BD).stored, 0xFF0277BD);
  });
}
