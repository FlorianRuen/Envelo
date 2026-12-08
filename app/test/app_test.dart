import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:envelo/src/shell/floating_nav_bar.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// The editable text inside the [index]th form field on screen.
Finder fieldInput(int index) => find.descendant(
  of: find.byType(TextFormField).at(index),
  matching: find.byType(EditableText),
);

void main() {
  group('first launch', () {
    testWidgets('a fresh install opens the setup assistant', (tester) async {
      await pumpApp(tester);
      expect(find.text('Bienvenue dans Envelo'), findsOneWidget);
      expect(find.byType(FloatingNavBar), findsNothing);
    });

    testWidgets('the setup assistant creates the budget and opens home', (
      tester,
    ) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester);

      await tester.tap(find.text('Suivant'));
      await settle(tester);
      expect(find.text('Votre foyer'), findsOneWidget);

      // The salary is required to go on.
      await tester.tap(find.text('Suivant'));
      await settle(tester);
      expect(find.text('Votre foyer'), findsOneWidget);
      expect(find.text('Saisissez un montant valide'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Prénom'),
        'Florian',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Salaire net'),
        '2000',
      );
      await settle(tester);
      expect(findAmount('2 000,00 €'), findsOneWidget);
      await tester.tap(find.text('Suivant'));
      await settle(tester);

      expect(find.text('Quand votre budget recommence-t-il ?'), findsOneWidget);
      await tester.tap(find.text('Suivant'));
      await settle(tester);

      expect(find.text('Vos enveloppes'), findsOneWidget);
      // Rent is the first template.
      await tester.enterText(fieldInput(0), '800');
      await settle(tester);
      await tester.tap(find.text('Suivant'));
      await settle(tester);

      expect(find.text('Prélèvements récurrents'), findsOneWidget);
      await tester.tap(find.text('Suivant'));
      await settle(tester);

      expect(find.text('C’est prêt'), findsOneWidget);
      await tester.tap(find.text('Commencer'));
      await settle(tester);

      expect(find.text('DISPONIBLE'), findsOneWidget);
      expect(find.byType(FloatingNavBar), findsOneWidget);

      final snapshot = (await tester.runAsync(app.repository.loadSnapshot))!;
      expect(snapshot.members.single.name, 'Florian');
      expect(snapshot.settings.periodRule.startDay, 1);
      final summary = BudgetEngine.summarize(
        snapshot.data,
        snapshot.periodOf(testToday),
        today: testToday,
      );
      expect(summary.income, eur(2000));
      expect(summary.allocated, eur(800));
      expect(
        snapshot.data.envelopes.map((e) => e.name),
        containsAll(['Loyer', 'Divers']),
      );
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
      expect(find.text('À ALLOUER'), findsOneWidget);
      expect(findAmount('900,00 €'), findsOneWidget);
      expect(find.text('Loyer'), findsWidgets);
      expect(findAmount('15,99 € sur 100,00 €'), findsOneWidget);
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

      // The amount, the first input of the sheet.
      await tester.enterText(find.byType(EditableText).first, '12,50');
      await tester.tap(find.text('Ajouter'));
      await settle(tester);
      expect(find.text('Choisissez une enveloppe'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Courses'));
      await tester.tap(find.text('Ajouter'));
      await settle(tester);

      expect(find.text('Nouvelle dépense'), findsNothing);
      expect(findAmount('12,50 € sur 200,00 €'), findsOneWidget);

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
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Montant par période'),
        '150',
      );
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

      Finder inSheet(Finder finder) =>
          find.descendant(of: find.byType(BottomSheet), matching: finder);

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

      expect(find.widgetWithText(AppBar, 'Réglages'), findsOneWidget);
    });
  });
}
