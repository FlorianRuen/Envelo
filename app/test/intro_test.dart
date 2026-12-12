// Spec 0006: the intro slides on first launch, and their four points in
// About.
import 'package:envelo/src/features/intro/intro_pictures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

const _fresh = {'intro.seen': false};

const _titles = [
  'Chaque montant a sa place',
  'Saisi une seule fois',
  'Rien qu’à vous',
  'Libre et à jour',
];

const _welcome = 'Votre budget, une enveloppe à la fois';

Finder _button(String label) => find.widgetWithText(FilledButton, label);

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.tap(_button(label));
  await settle(tester);
}

/// Only [index]'s slide title is on screen.
void _expectSlide(int index) {
  for (final (i, title) in _titles.indexed) {
    expect(find.text(title), i == index ? findsOneWidget : findsNothing);
  }
}

void main() {
  testWidgets('AC1: four slides before Welcome, in order, no skip', (
    tester,
  ) async {
    final app = await pumpApp(tester, preferences: _fresh);

    for (var i = 0; i < 4; i++) {
      _expectSlide(i);
      expect(find.text(_welcome), findsNothing);
      expect(find.textContaining('Passer'), findsNothing);
      if (i < 3) await _tap(tester, 'Suivant');
    }
    expect(_button('Suivant'), findsNothing);
    await _tap(tester, 'Continuer');

    expect(find.text(_welcome), findsOneWidget);
    expect(app.preferences.getBool('intro.seen'), isTrue);
  });

  testWidgets('AC2: swiping goes both ways; back goes to the previous one', (
    tester,
  ) async {
    await pumpApp(tester, preferences: _fresh);

    await tester.drag(find.byType(PageView), const Offset(-500, 0));
    await settle(tester);
    _expectSlide(1);
    await tester.drag(find.byType(PageView), const Offset(-500, 0));
    await settle(tester);
    _expectSlide(2);
    await tester.drag(find.byType(PageView), const Offset(500, 0));
    await settle(tester);
    _expectSlide(1);

    await tester.binding.handlePopRoute();
    await settle(tester);
    _expectSlide(0);
  });

  testWidgets('AC3: closed on slide 3, they start again; passed, Welcome', (
    tester,
  ) async {
    final app = await pumpApp(tester, preferences: _fresh);
    await _tap(tester, 'Suivant');
    await _tap(tester, 'Suivant');
    _expectSlide(2);

    await restartApp(tester, app);
    _expectSlide(0);
    expect(app.preferences.getBool('intro.seen'), isNot(isTrue));

    for (var i = 0; i < 3; i++) {
      await _tap(tester, 'Suivant');
    }
    await _tap(tester, 'Continuer');
    await restartApp(tester, app);
    expect(find.text(_welcome), findsOneWidget);
    expect(find.text(_titles.first), findsNothing);
  });

  testWidgets('AC4: with a budget on the device, no slides', (tester) async {
    await pumpApp(tester, plan: samplePlan(), preferences: _fresh);

    expect(find.text('DISPONIBLE'), findsOneWidget);
    expect(find.text(_titles.first), findsNothing);
  });

  group('AC5: the pictures', () {
    test('play for at most 1.5 s', () {
      expect(
        IntroPicture.duration,
        lessThanOrEqualTo(const Duration(milliseconds: 1500)),
      );
    });

    /// The opacity of the first part of slide [index]'s picture that fades
    /// in: 0 at its first frame, 1 at its last.
    double fadeIn(WidgetTester tester, int index) => tester
        .widget<Opacity>(
          find
              .descendant(
                of: find.byWidgetPredicate(
                  (widget) => widget is IntroPicture && widget.index == index,
                ),
                matching: find.byType(Opacity),
              )
              .first,
        )
        .opacity;

    testWidgets('start from their first frame, then stay at the last', (
      tester,
    ) async {
      await pumpApp(tester, preferences: _fresh);
      // pumpApp lets everything finish: the picture is at its last frame.
      expect(fadeIn(tester, 0), 1);

      // Slide 2 starts when it becomes the current one.
      await tester.tap(_button('Suivant'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(fadeIn(tester, 1), 0);
      await settle(tester);
      expect(fadeIn(tester, 1), 1);
    });

    testWidgets('with animations off, the last frame at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpApp(tester, preferences: _fresh);

      await tester.tap(_button('Suivant'));
      await tester.pump();
      // The next slide at once, its picture already at its last frame.
      _expectSlide(1);
      expect(fadeIn(tester, 1), 1);
    });
  });

  testWidgets('AC6: a screen reader reads the slide, not its picture', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, preferences: _fresh);

    expect(
      find.bySemanticsLabel(RegExp('^Diapositive 1 sur 4')),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp(_titles.first)), findsOneWidget);
    // The picture's example envelope is drawn, not read.
    expect(find.text('Courses'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Courses')), findsNothing);
    semantics.dispose();
  });

  testWidgets('AC8: About shows the four points (spec 0014, R16)', (
    tester,
  ) async {
    setLargeScreen(tester);
    await pumpApp(tester, plan: samplePlan());
    await openSettingsFromHome(tester, 'Réglages');

    final row = find.text('À propos');
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapVisible(tester, row);
    expect(find.text('Ce que fait Envelo'.toUpperCase()), findsOneWidget);
    for (final title in _titles) {
      await tester.scrollUntilVisible(
        find.text(title),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text(title), findsOneWidget);
    }
    expect(find.byType(PageView), findsNothing);
    expect(find.byType(IntroPicture), findsNothing);
  });
}
