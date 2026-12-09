// Spec 0003, R7 and R8: the "Finish setting up" card on Home.

import 'dart:ui' show CheckedState;

import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const _active = {'finishSetup.active': true};

final _household = find.text('Ajoutez les personnes de votre foyer');
final _recurring = find.text('Ajoutez vos abonnements et factures régulières');
final _envelopes = find.text('Vérifiez vos enveloppes');

/// Whether the item with [label] is read as ticked.
bool _ticked(WidgetTester tester, Finder label) =>
    tester.getSemantics(label).getSemanticsData().flagsCollection.isChecked ==
    CheckedState.isTrue;

void main() {
  testWidgets('R7: three items, ticked from the data', (tester) async {
    final semantics = tester.ensureSemantics();
    setLargeScreen(tester);
    // One member, and a recurring payment (Netflix).
    await pumpApp(tester, plan: samplePlan(), preferences: _active);

    expect(find.text('TERMINEZ LA CONFIGURATION'), findsOneWidget);
    expect(_ticked(tester, _household), isFalse);
    expect(_ticked(tester, _recurring), isTrue);
    expect(_ticked(tester, _envelopes), isFalse);
    semantics.dispose();
  });

  testWidgets('R7: each item opens its screen; envelopes is then ticked', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    setLargeScreen(tester);
    await pumpApp(tester, plan: samplePlan(), preferences: _active);

    await tapVisible(tester, _household);
    expect(find.text('Foyer et revenus'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);

    await tapVisible(tester, _envelopes);
    expect(find.byTooltip('Nouvelle enveloppe'), findsOneWidget);
    await tester.tap(navItem('Accueil'));
    await settle(tester);
    expect(_ticked(tester, _envelopes), isTrue);

    await tapVisible(tester, _recurring);
    expect(find.text('Netflix'), findsWidgets);
    semantics.dispose();
  });

  testWidgets('R7: dismissed, it does not come back', (tester) async {
    setLargeScreen(tester);
    final app = await pumpApp(tester, plan: samplePlan(), preferences: _active);

    await tapVisible(tester, find.byTooltip('Masquer'));
    expect(find.text('TERMINEZ LA CONFIGURATION'), findsNothing);

    await restartApp(tester, app);
    expect(find.text('TERMINEZ LA CONFIGURATION'), findsNothing);
  });

  testWidgets('R7: all done, the card is gone for good', (tester) async {
    setLargeScreen(tester);
    final app = await pumpApp(
      tester,
      plan: samplePlan(otherMembers: ['Camille']),
      preferences: {..._active, 'finishSetup.envelopesSeen': true},
    );

    expect(find.text('TERMINEZ LA CONFIGURATION'), findsNothing);
    expect(app.preferences.getBool('finishSetup.closed'), isTrue);
  });

  testWidgets('R8: a budget not made by the quick start shows no card', (
    tester,
  ) async {
    // A restored backup, or a budget made before the quick start existed.
    setLargeScreen(tester);
    await pumpApp(tester, plan: samplePlan());

    expect(find.text('TERMINEZ LA CONFIGURATION'), findsNothing);
  });
}
