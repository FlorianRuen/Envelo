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
      find.byType(EnveloLogo),
      200,
      scrollable: find.byType(Scrollable).last,
    );

    final mark = tester.getSemantics(find.byType(EnveloLogo));
    expect(mark.label, 'Envelo');
    expect(mark.getSemanticsData().flagsCollection.isImage, isTrue);
    expect(mark.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);

    // The row beside it is read as before, not as a picture.
    final row = tester.getSemantics(find.textContaining('GPL'));
    expect(row.label, startsWith('Envelo\n'));
    expect(row.getSemanticsData().flagsCollection.isImage, isFalse);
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
