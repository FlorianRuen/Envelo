// Spec 0002, R22 and AC5: every screen of the screenshots works at 200 %
// system text size, without text cut off or overlapping. A layout that
// does not fit (a RenderFlex overflow) fails the test.
//
// The images are not committed. To look at them:
//   flutter test test_screenshots/large_text_test.dart --dart-define=LARGE_TEXT_IMAGES=true --update-goldens
// writes them to app/test_screenshots/large_text/ (ignored by git).
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_screens.dart';
import 'demo_budget.dart';

const _writeImages = bool.fromEnvironment('LARGE_TEXT_IMAGES');

void main() {
  for (final language in ['en', 'fr']) {
    final demo = DemoBudget(language);
    group('$language at 200 %', () {
      for (final screen in screenCases(demo)) {
        testWidgets(screen.name, (tester) async {
          final app = await pumpEnvelo(
            tester,
            demo,
            Brightness.light,
            withBudget: screen.withBudget,
            introSeen: !showsIntro(screen),
            notificationsInvite: showsNotificationsInvite(screen),
            textScale: 2,
          );
          await screen.go?.call(app);
          expect(tester.takeException(), isNull);
          if (_writeImages) {
            await expectLater(
              await app.capture(),
              matchesGoldenFile('large_text/$language/${screen.name}.png'),
            );
          }
        });
      }
    });
  }

  // #60: a long word in a transaction's label is not cut in the middle.
  testWidgets('fr at 200 %: a long word of a transaction on one line', (
    tester,
  ) async {
    final app = await pumpEnvelo(
      tester,
      DemoBudget('fr'),
      Brightness.light,
      withBudget: true,
      textScale: 2,
    );
    await screenCases(DemoBudget('fr'))
        .firstWhere((s) => s.name == 'transactions')
        .go!(app);
    final label = tester.renderObject<RenderParagraph>(
      find.text('Supermarché').first,
    );
    final lines = label
        .getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: 11),
        )
        .map((box) => box.top)
        .toSet();
    expect(lines, hasLength(1));
  });
}
