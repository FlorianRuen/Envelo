// Spec 0004: the floating navigation bar and home.
import 'package:envelo/src/shell/floating_nav_bar.dart';
import 'package:envelo/src/theme/app_theme.dart';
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
      expect(find.byTooltip('Nouveau prélèvement'), findsOneWidget);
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
      expect(find.text('Réglages'), findsOneWidget);
      expect(find.byType(FloatingNavBar), findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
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

    testWidgets('spec 0019, R1 to R3: available, spent, in envelopes, the '
        'income row, no small tiles', (tester) async {
      final semantics = tester.ensureSemantics();
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      // 1 100 € allocated, Netflix 15.99 € taken on 5 December, nothing
      // else to come in the period; 2 000 € of income.
      expect(findAmount('1 084,01 €'), findsOneWidget);
      expect(find.text('21 jours restants'), findsOneWidget);
      expect(findAmount('15,99 € dépensés', exact: true), findsOneWidget);
      expect(
        findAmount('sur 1 100,00 € dans les enveloppes', exact: true),
        findsOneWidget,
      );
      expect(
        findAmount('Revenus 2 000,00 € · 900,00 € à allouer', exact: true),
        findsOneWidget,
      );
      expect(find.text('PAR JOUR'), findsNothing);
      expect(find.text('À ALLOUER'), findsNothing);
      // The income row is a button that reads its text, at least 48 high.
      final row = find.bySemanticsLabel(
        RegExp(r'^Revenus 2.000,00.€ · 900,00.€ à allouer$'),
      );
      expect(
        tester.getSemantics(row),
        isSemantics(isButton: true, hasTapAction: true),
      );
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
      semantics.dispose();
    });

    testWidgets('spec 0019, R2: more allocated than earned, in red', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan(rent: 2500));

      final text = findAmount(
        'Revenus 2 000,00 € · 800,00 € alloués en trop',
        exact: true,
      );
      expect(text, findsOneWidget);
      final over =
          (tester.widget<Text>(text).textSpan! as TextSpan).children!.last;
      expect(over.style?.color, BudgetColors.light.overspent);
      expect(find.text('TROP ALLOUÉ'), findsNothing);
    });

    testWidgets('spec 0019, R2: the income row and "See all" open the '
        'envelopes', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      await tester.tap(findAmount('à allouer'));
      await settle(tester);
      expect(find.byTooltip('Nouvelle enveloppe'), findsOneWidget);

      await tester.tap(navItem('Accueil'));
      await settle(tester);
      await tester.tap(find.text('Tout voir'));
      await settle(tester);
      expect(find.byTooltip('Nouvelle enveloppe'), findsOneWidget);
    });

    testWidgets('spec 0019, R4: another period, its own amounts', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      // 28 December – 27 January: Netflix on 5 January is to come.
      await tester.tap(find.byTooltip('Période suivante'));
      await settle(tester);
      // On Home's card and on the TV envelope's card.
      expect(
        findAmount('0,00 € dépensés · 15,99 € à venir', exact: true),
        findsNWidgets(2),
      );
      expect(findAmount('Revenus 2 000,00 €'), findsOneWidget);
      expect(find.text('PAR JOUR'), findsNothing);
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
      expect(findAmount('15,99 € dépensés sur 100,00 €'), findsOneWidget);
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
