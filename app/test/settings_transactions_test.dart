// Spec 0004: settings with the household card, transactions by day.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  group('settings (R21 to R23)', () {
    testWidgets('R22: the household card', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());
      await openSettingsFromHome(tester, 'Réglages');

      expect(find.text('Florian'), findsOneWidget);
      // Set up on 7 December, in the period that started on 28 November.
      expect(find.text('1 membre · depuis novembre 2026'), findsOneWidget);
      expect(findAmount('2 000,00 € / mois'), findsOneWidget);
      // Rent, groceries, TV and Misc.
      expect(find.text('4 enveloppes'), findsOneWidget);
      expect(find.text('1 récurrent'), findsOneWidget);

      await tester.tap(find.text('Modifier'));
      await settle(tester);
      expect(find.text('Foyer et revenus'), findsWidgets);
    });

    testWidgets('R22: the members, with commas and "and"', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan(otherMembers: ['Sam', 'Lou']));
      await openSettingsFromHome(tester, 'Réglages');

      expect(find.text('Florian, Sam et Lou'), findsOneWidget);
      expect(find.text('3 membres · depuis novembre 2026'), findsOneWidget);
    });
  });

  group('transactions (R24 to R28)', () {
    Future<void> openTransactions(WidgetTester tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan(periodStartDay: 1));
      await tester.tap(navItem('Transactions'));
      await settle(tester);
    }

    testWidgets('R24, R27: the summary, and each day with its total', (
      tester,
    ) async {
      await openTransactions(tester);

      // Netflix, 15.99 €, taken on Saturday 5 December.
      expect(findAmount('1 dépense · 15,99 € en décembre'), findsOneWidget);
      expect(find.text('SAMEDI 5'), findsOneWidget);
      expect(findAmount('-15,99 €', exact: true), findsNWidgets(2));
    });

    testWidgets('R25: a day of the strip shows only that day', (tester) async {
      final semantics = tester.ensureSemantics();
      await openTransactions(tester);

      await tester.tap(find.bySemanticsLabel('dimanche 6 décembre'));
      await settle(tester);
      expect(find.text('Netflix'), findsNothing);
      expect(find.text('Aucune transaction ne correspond'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('samedi 5 décembre'));
      await settle(tester);
      expect(find.text('Netflix'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('samedi 5 décembre')),
        isSemantics(isSelected: true),
      );

      // Tapped again, the whole period comes back.
      await tester.tap(find.bySemanticsLabel('samedi 5 décembre'));
      await settle(tester);
      expect(
        tester.getSemantics(find.bySemanticsLabel('samedi 5 décembre')),
        isSemantics(isSelected: false),
      );
      semantics.dispose();
    });

    testWidgets('R28: search by note or envelope name', (tester) async {
      await openTransactions(tester);

      await tester.tap(find.byTooltip('Rechercher'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'netf');
      await tester.pump();
      expect(find.text('Netflix'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'abonnements');
      await tester.pump();
      expect(find.text('Netflix'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'loyer');
      await tester.pump();
      expect(find.text('Netflix'), findsNothing);
      expect(find.text('Aucune transaction ne correspond'), findsOneWidget);

      // Closing the search shows everything again.
      await tester.tap(find.byTooltip('Rechercher'));
      await settle(tester);
      expect(find.text('Netflix'), findsOneWidget);
    });
  });
}
