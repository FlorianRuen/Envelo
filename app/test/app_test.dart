import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:envelo/src/shell/floating_nav_bar.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  group('first launch', () {
    testWidgets('a fresh install opens the welcome screen', (tester) async {
      await pumpApp(tester);
      expect(
        find.text('Votre budget, une enveloppe à la fois'),
        findsOneWidget,
      );
      expect(find.byType(FloatingNavBar), findsNothing);
    });
  });

  group('with a budget', () {
    testWidgets('home shows the current period and what is left', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      // Period 28 Nov – 27 Dec: 2 000 € income, 1 100 € allocated, Netflix
      // already taken on 5 Dec.
      expect(find.text('DISPONIBLE'), findsOneWidget);
      expect(
        findAmount('Revenus 2 000,00 € · 900,00 € à allouer'),
        findsOneWidget,
      );
      expect(find.text('Loyer'), findsWidgets);
      expect(findAmount('15,99 € dépensés sur 100,00 €'), findsOneWidget);
    });

    testWidgets('previous periods can be browsed', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      await tester.tap(find.byTooltip('Période précédente'));
      await settle(tester);
      expect(find.text('Période terminée'), findsOneWidget);

      await tester.tap(find.text('Revenir à aujourd’hui'));
      await settle(tester);
      expect(find.text('Période terminée'), findsNothing);
    });

    testWidgets('an expense needs an envelope, then is deducted from it', (
      tester,
    ) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());

      await tester.tap(find.byType(MainActionButton));
      await settle(tester);
      expect(find.text('Nouvelle dépense'), findsOneWidget);

      // The amount, on the keypad.
      await typeOnKeypad(tester, '12,5');
      await tester.tap(findAmount('Ajouter 12,50 €'));
      await settle(tester);
      expect(find.text('Choisissez une enveloppe'), findsOneWidget);

      await tester.tap(find.text('Courses'));
      await tester.tap(findAmount('Ajouter 12,50 €'));
      await settle(tester);

      expect(find.text('Nouvelle dépense'), findsNothing);
      expect(findAmount('12,50 € dépensés sur 200,00 €'), findsOneWidget);

      final snapshot = (await tester.runAsync(app.repository.loadSnapshot))!;
      final added = snapshot.data.transactions.singleWhere(
        (t) => t.recurringRuleId == null,
      );
      expect(added.amount, eur(12.5));
      expect(added.date, testToday);
      expect(added.kind, TransactionKind.expense);
      expect(snapshot.envelope(added.envelopeId)!.name, 'Courses');
    });

    testWidgets('a deleted transaction can be restored', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());

      Future<int> count() async {
        final snapshot = await tester.runAsync(app.repository.loadSnapshot);
        return snapshot!.data.transactions.length;
      }

      await tester.tap(navItem('Transactions'));
      await settle(tester);
      expect(find.text('Netflix'), findsOneWidget);

      await tester.drag(find.byType(Dismissible).first, const Offset(-600, 0));
      await settle(tester);
      expect(find.text('Netflix'), findsNothing);
      expect(find.text('Transaction supprimée'), findsOneWidget);
      expect(await count(), 0);

      await tester.tap(find.widgetWithText(SnackBarAction, 'Annuler'));
      await settle(tester);
      expect(find.text('Netflix'), findsOneWidget);
      expect(await count(), 1);
    });

    testWidgets('a new envelope changes what is left to allocate', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      await tester.tap(navItem('Enveloppes'));
      await settle(tester);
      expect(findAmount('900,00 €'), findsOneWidget);
      await tester.tap(find.byTooltip('Nouvelle enveloppe'));
      await settle(tester);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nom'),
        'Sorties',
      );
      // The amount per period, under its eyebrow (spec 0008, R17).
      expect(find.text('PAR PÉRIODE'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(1), '150');
      await tester.tap(find.text('Créer'));
      await settle(tester);

      expect(find.text('Sorties'), findsOneWidget);
      expect(findAmount('150,00 € par période'), findsOneWidget);
      expect(findAmount('750,00 €'), findsOneWidget);
    });

    testWidgets('a new envelope takes the colour of its icon, until one '
        'is picked by hand (spec 0002, R18)', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());
      await tester.tap(navItem('Enveloppes'));
      await settle(tester);
      await tester.tap(find.byTooltip('Nouvelle enveloppe'));
      await settle(tester);

      // The icons of the editor's grid (spec 0008, R18), not the preview.
      Finder inSheet(Finder finder) =>
          find.descendant(of: find.byType(Wrap).first, matching: finder);

      /// The colour with the check mark.
      Color? selectedColour() => tester
          .widget<CircleAvatar>(
            find.ancestor(
              of: find.byIcon(Icons.check_rounded),
              matching: find.byType(CircleAvatar),
            ),
          )
          .backgroundColor;

      await tapVisible(
        tester,
        inSheet(find.byIcon(Icons.shopping_cart_rounded)),
      );
      expect(selectedColour(), const Color(0xFF2E7D32)); // green

      await tapVisible(tester, inSheet(find.byIcon(Icons.local_bar_rounded)));
      expect(selectedColour(), const Color(0xFF7B2FA8)); // purple

      // Blue, picked by hand: a new icon leaves it.
      final blue = find.byWidgetPredicate(
        (w) =>
            w is CircleAvatar && w.backgroundColor == const Color(0xFF0272B5),
      );
      await tapVisible(tester, blue);
      await tapVisible(tester, inSheet(find.byIcon(Icons.home_rounded)));
      expect(selectedColour(), const Color(0xFF0272B5));
    });

    testWidgets('recurring payments show their monthly and yearly cost', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      await tester.tap(navItem('Récurrents'));
      await settle(tester);

      expect(find.text('Netflix'), findsOneWidget);
      expect(findAmount('191,88 €'), findsOneWidget);
    });
  });

  group('settings', () {
    testWidgets('switching to dark theme applies and is saved', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan(), locale: 'en');

      await openSettingsFromHome(tester, 'Settings');
      await tester.tap(find.text('Dark'));
      await settle(tester);

      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, ThemeMode.dark);
      expect(app.preferences.getString('settings.themeMode'), 'dark');
    });

    testWidgets('switching language updates the interface', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan(), locale: 'en');

      await openSettingsFromHome(tester, 'Settings');
      await tester.tap(find.text('English'));
      await settle(tester);
      await tester.tap(find.text('Français').last);
      await settle(tester);

      expect(find.text('Réglages'), findsOneWidget);
    });
  });
}
