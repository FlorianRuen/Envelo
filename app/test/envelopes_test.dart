// Spec 0008, part 1: Envelopes, an envelope's screen and the envelope
// editor.
import 'package:envelo/src/features/envelopes/envelope_editor.dart';
import 'package:envelo/src/features/envelopes/envelope_screen.dart';
import 'package:envelo/src/features/envelopes/envelopes_screen.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Future<BudgetSnapshot> _snapshot(WidgetTester tester, TestApp app) async =>
    (await tester.runAsync(app.repository.loadSnapshot))!;

Future<void> _openEnvelopes(WidgetTester tester) async {
  await tester.tap(navItem('Enveloppes'));
  await settle(tester);
}

/// The row of [name] on Envelopes, as screen readers see it.
Semantics _row(WidgetTester tester, String name) => tester.widget<Semantics>(
  find
      .ancestor(
        of: find.descendant(
          of: find.byType(EnvelopesScreen),
          matching: find.text(name),
        ),
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.customSemanticsActions != null,
        ),
      )
      .first,
);

VoidCallback? _action(Semantics row, String label) => row
    .properties
    .customSemanticsActions!
    .entries
    .where((e) => e.key.label == label)
    .firstOrNull
    ?.value;

void main() {
  group('Envelopes', () {
    testWidgets('AC1, AC2: to allocate, then the envelopes as rows', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());
      await _openEnvelopes(tester);

      expect(find.text('À ALLOUER'), findsOneWidget);
      expect(findAmount('900,00 €', exact: true), findsOneWidget);
      expect(
        findAmount('2 000,00 € de revenus · 1 100,00 € alloués'),
        findsOneWidget,
      );
      expect(findAmount('200,00 € par période'), findsOneWidget);
      // Misc says what it is for.
      expect(
        find.text('Pour tout ce qui n’entre nulle part ailleurs'),
        findsOneWidget,
      );
      // No handle, no "⋮" menu, no floating button (AC1).
      expect(find.byIcon(Icons.drag_handle_rounded), findsNothing);
      expect(find.byType(PopupMenuButton<String>), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
    });

    testWidgets('R6: more allocated than earned', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan(rent: 2500));
      await _openEnvelopes(tester);

      expect(
        find.descendant(
          of: find.byType(EnvelopesScreen),
          matching: find.text('TROP ALLOUÉ'),
        ),
        findsOneWidget,
      );
      expect(findAmount('800,00 €', exact: true), findsWidgets);
    });

    testWidgets('R8: tapping an envelope opens its screen', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());
      await _openEnvelopes(tester);

      await tester.tap(find.text('Courses'));
      await settle(tester);
      expect(find.byType(EnvelopeScreen), findsOneWidget);
      expect(find.text('RESTE'), findsOneWidget);

      await tester.tap(find.byTooltip('Retour'));
      await settle(tester);
      expect(find.byType(EnvelopeScreen), findsNothing);
      expect(find.byType(EnvelopesScreen), findsOneWidget);
    });

    testWidgets('AC3: a long press and a drag move an envelope', (
      tester,
    ) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      await _openEnvelopes(tester);

      final rent = tester.getCenter(find.text('Loyer'));
      final groceries = tester.getCenter(find.text('Courses'));
      final gesture = await tester.startGesture(groceries);
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(Offset(0, (rent.dy - groceries.dy - 20) / 10));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesture.up();
      await settle(tester);

      final snapshot = await _snapshot(tester, app);
      final order = [...snapshot.data.envelopes]
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      expect(order.indexWhere((e) => e.name == 'Courses'), 0);
      expect(
        tester.getTopLeft(find.text('Courses')).dy,
        lessThan(tester.getTopLeft(find.text('Loyer')).dy),
      );
    });

    testWidgets('AC3: screen readers move an envelope up and down', (
      tester,
    ) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      await _openEnvelopes(tester);

      Future<List<String>> order() async {
        final snapshot = await _snapshot(tester, app);
        return ([...snapshot.data.envelopes]
              ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)))
            .map((e) => e.name)
            .toList();
      }

      final before = await order();
      final first = before.first;
      expect(_action(_row(tester, first), 'Monter'), isNull);
      expect(_action(_row(tester, before.last), 'Descendre'), isNull);

      _action(_row(tester, before[1]), 'Monter')!();
      await settle(tester);
      expect(await order(), [before[1], before[0], ...before.skip(2)]);

      _action(_row(tester, before[1]), 'Descendre')!();
      await settle(tester);
      expect(await order(), before);
    });

    testWidgets('AC3a: archived envelopes, folded, open read-only on their '
        'last period', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());
      await _openEnvelopes(tester);
      expect(find.textContaining('ARCHIVÉES'), findsNothing);

      // Archive Groceries from its editor.
      await tester.tap(find.text('Courses'));
      await settle(tester);
      await tester.tap(find.text('Modifier'));
      await settle(tester);
      await tapVisible(tester, find.text('Archiver l’enveloppe'));
      expect(find.text('Archiver « Courses » ?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Archiver'));
      await settle(tester);

      // Back on Envelopes, where it is folded away.
      expect(find.byType(EnvelopeScreen), findsNothing);
      expect(find.byType(EnvelopeEditor), findsNothing);
      expect(find.text('Courses'), findsNothing);
      expect(find.text('ARCHIVÉES · 1'), findsOneWidget);

      await tapVisible(tester, find.text('ARCHIVÉES · 1'));
      expect(find.text('Courses'), findsOneWidget);
      // Archived from the current period, which started on 28 November.
      expect(find.text('Archivée le 28 nov.'), findsOneWidget);

      await tapVisible(tester, find.text('Courses'));
      expect(find.byType(EnvelopeScreen), findsOneWidget);
      // Read-only: no "Edit", no "+".
      expect(find.text('Modifier'), findsNothing);
      expect(find.byTooltip('Nouvelle dépense'), findsNothing);
      expect(find.text('Archivée le 28 nov.'), findsOneWidget);
      // Its last period, and no later one.
      expect(find.text('28 oct. – 27 nov.'), findsOneWidget);
      final next = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.chevron_right_rounded),
      );
      expect(next.onPressed, isNull);

      await tester.tap(find.byTooltip('Période précédente'));
      await settle(tester);
      expect(find.text('28 sept. – 27 oct.'), findsOneWidget);
      await tester.tap(find.byTooltip('Période suivante'));
      await settle(tester);
      expect(find.text('28 oct. – 27 nov.'), findsOneWidget);
    });
  });

  group("An envelope's screen", () {
    testWidgets('AC4: opened from Home, with what is left, its recurring '
        'payments and its transactions', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      await tester.tap(find.text('Abonnements TV'));
      await settle(tester);
      expect(find.byType(EnvelopeScreen), findsOneWidget);
      expect(find.text('RESTE'), findsOneWidget);
      expect(findAmount('84,01 €', exact: true), findsOneWidget);
      expect(findAmount('15,99 € dépensés sur 100,00 €'), findsOneWidget);
      // Netflix, its recurring payment, and the payment taken on the 5th.
      expect(find.text('RÉCURRENTS'), findsOneWidget);
      expect(find.text('Le 5 de chaque mois'), findsOneWidget);
      expect(find.text('CETTE PÉRIODE'), findsOneWidget);
      expect(find.text('Netflix'), findsNWidgets(2));
    });

    testWidgets('R12, R13: no recurring section, and a sentence, when there '
        'is nothing', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      await tester.tap(find.text('Courses'));
      await settle(tester);
      expect(find.text('RÉCURRENTS'), findsNothing);
      expect(
        find.text(
          'Rien de dépensé dans cette enveloppe pour l’instant cette période.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('R11: the period moves with the capsule, and comes back', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      await tester.tap(find.text('Abonnements TV'));
      await settle(tester);
      expect(find.text('28 nov. – 27 déc.'), findsOneWidget);
      await tester.tap(find.byTooltip('Période précédente'));
      await settle(tester);
      expect(find.text('28 oct. – 27 nov.'), findsOneWidget);
      // The budget starts in this period: nothing allocated or spent before.
      expect(findAmount('0,00 € dépensés sur 0,00 €'), findsOneWidget);
      await tester.tap(find.text('Revenir à aujourd’hui'));
      await settle(tester);
      expect(find.text('28 nov. – 27 déc.'), findsOneWidget);
    });

    testWidgets('R13: a transaction opens in the add-expense screen', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      await tester.tap(find.text('Abonnements TV'));
      await settle(tester);
      await tapVisible(tester, find.text('Netflix').last);
      expect(find.text('Modifier la transaction'), findsOneWidget);
    });

    testWidgets('AC4: opened from the envelope of a transaction', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());

      await tester.tap(navItem('Transactions'));
      await settle(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(ListTile),
          matching: find.bySemanticsLabel('Abonnements TV'),
        ),
      );
      await settle(tester);
      expect(find.byType(EnvelopeScreen), findsOneWidget);
      expect(find.text('RÉCURRENTS'), findsOneWidget);
    });
  });

  group('Envelope editor', () {
    testWidgets('AC5: edits the name and the amount from this period', (
      tester,
    ) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());

      await tester.tap(find.text('Courses'));
      await settle(tester);
      await tester.tap(find.text('Modifier'));
      await settle(tester);

      // Full height, with its title and the hint about past periods.
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Modifier l’enveloppe'), findsOneWidget);
      expect(
        find.text(
          'A new amount applies from the current period; past periods keep '
          'theirs.',
        ),
        findsNothing,
      );
      expect(
        find.textContaining('Un nouveau montant s’applique'),
        findsOneWidget,
      );
      expect(find.text('ICÔNE'), findsOneWidget);
      expect(find.text('COULEUR'), findsOneWidget);
      expect(find.text('Archiver l’enveloppe'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nom'),
        'Alimentation',
      );
      await tester.enterText(find.byType(TextFormField).at(1), '250');
      await tester.tap(find.text('Enregistrer'));
      await settle(tester);

      expect(find.byType(EnvelopeEditor), findsNothing);
      expect(find.text('Alimentation'), findsOneWidget);
      final snapshot = await _snapshot(tester, app);
      final envelope = snapshot.data.envelopes.singleWhere(
        (e) => e.name == 'Alimentation',
      );
      final allocations = snapshot.data.allocations
          .where((a) => a.envelopeId == envelope.id)
          .toList();
      expect(allocations.map((a) => a.amount), contains(eur(250)));
      // From the current period, which started on 28 November.
      expect(
        allocations.singleWhere((a) => a.amount == eur(250)).from,
        d('2026-11-28'),
      );
    });

    testWidgets('R19: Misc cannot be archived', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());
      await _openEnvelopes(tester);

      await tapVisible(tester, find.text('Divers'));
      await tester.tap(find.text('Modifier'));
      await settle(tester);
      expect(find.text('Modifier l’enveloppe'), findsOneWidget);
      expect(find.text('Archiver l’enveloppe'), findsNothing);
    });

    testWidgets('R15: a new envelope has no archive button', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());
      await _openEnvelopes(tester);

      await tester.tap(find.byTooltip('Nouvelle enveloppe'));
      await settle(tester);
      expect(find.text('Nouvelle enveloppe'), findsOneWidget);
      expect(find.text('Créer'), findsOneWidget);
      expect(find.text('Archiver l’enveloppe'), findsNothing);
      expect(find.text('Nom requis'), findsNothing);

      // A name is needed.
      await tester.tap(find.text('Créer'));
      await settle(tester);
      expect(find.byType(EnvelopeEditor), findsOneWidget);
    });

    testWidgets('AC16 (spec 0016): the car icon can be chosen; Transport is '
        'a train', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      await _openEnvelopes(tester);

      await tester.tap(find.byTooltip('Nouvelle enveloppe'));
      await settle(tester);
      expect(find.byIcon(Icons.train_rounded), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nom'),
        'Voiture',
      );
      await tapVisible(tester, find.byIcon(Icons.directions_car_rounded));
      await tester.tap(find.text('Créer'));
      await settle(tester);

      final snapshot = await _snapshot(tester, app);
      expect(
        snapshot.data.envelopes.singleWhere((e) => e.name == 'Voiture').icon,
        'car',
      );
    });
  });
}
