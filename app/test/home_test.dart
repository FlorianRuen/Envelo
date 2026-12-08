// Spec 0004: the floating navigation bar and home.
import 'package:envelo/src/shell/floating_nav_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  group('navigation (R6, R7)', () {
    testWidgets('four destinations, the current one marked for screen '
        'readers', (tester) async {
      final semantics = tester.ensureSemantics();
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      for (final label in ['Accueil', 'Enveloppes', 'Transactions']) {
        expect(navItem(label), findsOneWidget);
      }
      expect(
        tester.getSemantics(find.bySemanticsLabel('Accueil')),
        isSemantics(label: 'Accueil', isButton: true, isSelected: true),
      );

      await tester.tap(navItem('Récurrents'));
      await settle(tester);
      expect(find.widgetWithText(AppBar, 'Récurrents'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Accueil')),
        isSemantics(label: 'Accueil', isSelected: false),
      );
      semantics.dispose();
    });

    testWidgets('the centre button adds an expense from any tab', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());
      await tester.tap(navItem('Récurrents'));
      await settle(tester);

      await tester.tap(find.byType(MainActionButton));
      await settle(tester);
      expect(find.text('Nouvelle dépense'), findsOneWidget);
    });

    testWidgets('settings open from home, above the bar, and go back to it', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      await openSettingsFromHome(tester, 'Réglages');
      expect(find.widgetWithText(AppBar, 'Réglages'), findsOneWidget);
      expect(find.byType(FloatingNavBar), findsNothing);

      await tester.tap(find.byType(BackButton));
      await settle(tester);
      expect(find.text('DISPONIBLE'), findsOneWidget);
      expect(find.byType(FloatingNavBar), findsOneWidget);
    });
  });

  group('home', () {
    testWidgets('R8: a calendar month is titled by its name', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan(periodStartDay: 1));

      expect(find.text('Décembre'), findsOneWidget);
      expect(find.text('LUNDI 7 DÉCEMBRE'), findsOneWidget);
    });

    testWidgets('R8: another period is titled by its dates', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      expect(find.text('28 nov. – 27 déc.'), findsOneWidget);
    });

    testWidgets('R9, R10: available, per day and to allocate', (tester) async {
      final semantics = tester.ensureSemantics();
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      // 1 100 € allocated, Netflix 15.99 € taken on 5 December; 21 days
      // left on 7 December, 1 084.01 € / 21 = 51.61 €.
      expect(findAmount('1 084,01 €'), findsOneWidget);
      expect(find.text('21 jours restants'), findsOneWidget);
      expect(findAmount('15,99 € dépensés'), findsOneWidget);
      expect(findAmount('sur 1 100,00 €'), findsOneWidget);
      expect(find.text('PAR JOUR'), findsOneWidget);
      expect(findAmount('51,61 €', exact: true), findsOneWidget);
      expect(findAmount('900,00 €', exact: true), findsOneWidget);
      // Eyebrows are in capitals on screen, read as written, with the
      // amount of their tile.
      expect(find.bySemanticsLabel(RegExp('^Par jour\n')), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('R10: more allocated than earned', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan(rent: 2500));

      expect(find.text('TROP ALLOUÉ'), findsOneWidget);
      expect(find.text('À ALLOUER'), findsNothing);
      expect(findAmount('800,00 €', exact: true), findsOneWidget);
    });

    testWidgets('R10, R11: to allocate and "See all" open the envelopes', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      await tester.tap(find.text('À ALLOUER'));
      await settle(tester);
      expect(find.widgetWithText(AppBar, 'Enveloppes'), findsOneWidget);

      await tester.tap(navItem('Accueil'));
      await settle(tester);
      await tester.tap(find.text('Tout voir'));
      await settle(tester);
      expect(find.widgetWithText(AppBar, 'Enveloppes'), findsOneWidget);
    });

    testWidgets('R10: another period has no daily allowance', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      await tester.tap(find.byTooltip('Période précédente'));
      await settle(tester);
      expect(find.text('PAR JOUR'), findsNothing);
      expect(find.text('À ALLOUER'), findsOneWidget);

      await tester.tap(find.text('Revenir à aujourd’hui'));
      await settle(tester);
      expect(find.text('PAR JOUR'), findsOneWidget);
    });

    testWidgets('R11: envelopes in a grid of two, with their status', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      final rent = tester.getTopLeft(find.text('Loyer'));
      final groceries = tester.getTopLeft(find.text('Courses'));
      final tv = tester.getTopLeft(find.text('Abonnements TV'));
      expect(groceries.dy, rent.dy);
      expect(groceries.dx, greaterThan(rent.dx));
      expect(tv.dy, greaterThan(rent.dy));
      expect(tv.dx, rent.dx);
      expect(findAmount('15,99 € sur 100,00 €'), findsOneWidget);
    });

    testWidgets('R12: the upcoming payments', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan(periodStartDay: 1));

      // Netflix, on the 5th, comes again on 5 January: not in this period.
      expect(find.text('Prochains prélèvements'), findsNothing);

      await tester.tap(find.byTooltip('Période suivante'));
      await settle(tester);
      await tester.scrollUntilVisible(find.text('Netflix'), 200);
      expect(find.text('Prochains prélèvements'), findsOneWidget);
    });
  });
}
