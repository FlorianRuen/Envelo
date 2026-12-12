// Spec 0005: the mark in the app.
import 'package:envelo/src/brand/envelo_mark.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  testWidgets('R8: About shows the mark, a picture read "Envelo"', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    setLargeScreen(tester);
    await pumpApp(tester, plan: samplePlan());
    await openSettingsFromHome(tester, 'Réglages');
    await tester.scrollUntilVisible(
      find.text('À propos'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapVisible(tester, find.text('À propos'));

    // At 72 px in the header of About (spec 0014, R16).
    expect(tester.getSize(find.byType(EnveloLogo)), const Size.square(72));
    final mark = tester.getSemantics(find.byType(EnveloLogo));
    expect(mark.label, 'Envelo');
    expect(mark.getSemanticsData().flagsCollection.isImage, isTrue);
    expect(mark.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);

    // The name under it is read as text, not as a picture.
    final name = tester.getSemantics(find.text('Envelo').last);
    expect(name.getSemanticsData().flagsCollection.isImage, isFalse);
    semantics.dispose();
  });

  testWidgets('R8: Welcome shows the mark, a picture read "Envelo"', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester);

    final mark = tester.getSemantics(find.byType(EnveloLogo));
    expect(mark.label, 'Envelo');
    expect(mark.getSemanticsData().flagsCollection.isImage, isTrue);
    expect(mark.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
    semantics.dispose();
  });
}
