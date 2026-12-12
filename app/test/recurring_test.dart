// Spec 0008, part 2: Recurring and the recurring payment editor.
import 'package:envelo/src/features/recurring/recurring_editor.dart';
import 'package:envelo/src/widgets/envelope_picker.dart';
import 'package:envelo/src/widgets/large_amount_field.dart';
import 'package:envelo/src/widgets/money.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Future<BudgetSnapshot> _snapshot(WidgetTester tester, TestApp app) async =>
    (await tester.runAsync(app.repository.loadSnapshot))!;

Future<RecurringRule> _rule(
  WidgetTester tester,
  TestApp app,
  String name,
) async => (await _snapshot(
  tester,
  app,
)).data.recurringRules.singleWhere((r) => r.name == name);

Future<void> _openRecurring(WidgetTester tester) async {
  await tester.tap(navItem('Récurrents'));
  await settle(tester);
}

Finder _inEditor(Finder finder) =>
    find.descendant(of: find.byType(RecurringEditor), matching: finder);

/// Opens the editor of a new payment, with its name.
Future<void> _newPayment(WidgetTester tester, String name) async {
  await tester.tap(find.byTooltip('Nouveau prélèvement'));
  await settle(tester);
  await tester.enterText(find.widgetWithText(TextFormField, 'Nom'), name);
}

Future<void> _typePrice(WidgetTester tester, String amount) => tester.enterText(
  find.descendant(
    of: find.byType(LargeAmountField),
    matching: find.byType(TextFormField),
  ),
  amount,
);

Future<void> _save(WidgetTester tester, String label) async {
  await tester.tap(_inEditor(find.text(label)));
  await settle(tester);
}

List<(CalendarDate, Money)> _prices(RecurringRule rule) => [
  for (final change in rule.prices.changes) (change.from, change.value),
];

/// An ended payment: from January to June 2026.
Future<void> _addEnded(WidgetTester tester, TestApp app) async {
  final snapshot = await _snapshot(tester, app);
  final envelope = snapshot.data.envelopes.singleWhere(
    (e) => e.name == 'Courses',
  );
  await tester.runAsync(
    () => app.repository.saveRecurringRule(
      RecurringRuleDraft(
        name: 'Panier bio',
        envelopeId: envelope.id,
        frequency: RecurrenceFrequency.monthly,
        dayOfMonth: 10,
        startDate: d('2026-01-10'),
        endDate: d('2026-06-30'),
        prices: [Effective(d('2026-01-10'), eur(25))],
      ),
    ),
  );
  await settle(tester);
}

void main() {
  group('Recurring', () {
    testWidgets('AC1, AC6: the tiles, then the direct debits with a posted '
        'payment', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());
      await _openRecurring(tester);

      expect(find.text('PAR MOIS (MOYENNE)'), findsOneWidget);
      expect(find.text('SUR 12 MOIS'), findsOneWidget);
      expect(findAmount('191,88 €'), findsOneWidget);
      // Spec 0018, R7: DIRECT DEBITS and its summary.
      expect(find.text('PRÉLÈVEMENTS'), findsOneWidget);
      expect(findAmount('15,99 € par mois', exact: true), findsOneWidget);
      expect(find.text('Netflix'), findsOneWidget);
      expect(find.text('Le 5 de chaque mois · Abonnements TV'), findsOneWidget);
      // Taken on 5 December, in the period from 28 November.
      expect(find.text('Prélevé · 5 déc.'), findsOneWidget);
      expect(find.text('ABONNEMENTS'), findsNothing);
      expect(find.text('EN PLUSIEURS FOIS'), findsNothing);
      expect(find.text('TERMINÉS'), findsNothing);
      // No "⋮" menu, no floating button (AC1).
      expect(find.byType(PopupMenuButton<String>), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
    });

    testWidgets('R22: ended payments are folded', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      await _addEnded(tester, app);
      await _openRecurring(tester);

      expect(find.text('TERMINÉS'), findsOneWidget);
      expect(find.text('Panier bio'), findsNothing);
      await tapVisible(tester, find.text('TERMINÉS'));
      expect(find.text('Panier bio'), findsOneWidget);
      expect(find.text('Terminé'), findsOneWidget);
    });

    testWidgets('R24: the empty state', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      final netflix = await _rule(tester, app, 'Netflix');
      await tester.runAsync(
        () => app.repository.deleteRecurringRule(netflix.id),
      );
      await _openRecurring(tester);

      expect(find.text('Aucun prélèvement récurrent'), findsOneWidget);
      expect(find.byTooltip('Nouveau prélèvement'), findsOneWidget);
    });
  });

  group('Recurring payment editor (AC7)', () {
    testWidgets('monthly, fixed price, with an end date', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      await _openRecurring(tester);
      await _newPayment(tester, 'Salle de sport');

      // Full height, no drop-down field (R25, AC1).
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
      expect(find.byType(DropdownButtonFormField<int>), findsNothing);
      expect(find.text('Nouveau prélèvement'), findsWidgets);
      expect(
        _inEditor(find.text('Supprimer le paiement récurrent')),
        findsNothing,
      );

      await _typePrice(tester, '29,90');
      await tapVisible(tester, _inEditor(find.text('Courses')));
      await tapVisible(tester, find.widgetWithText(ChoiceChip, '31'));
      expect(
        find.text('Les mois plus courts, le dernier jour du mois est utilisé.'),
        findsOneWidget,
      );
      // The last payment: the date picker opens on the first one, 30 Nov.
      await tapVisible(tester, find.text('Dernier prélèvement (résiliation)'));
      await tester.tap(find.text('OK'));
      await settle(tester);
      expect(find.text('30 nov. 2026'), findsNWidgets(2));
      await _save(tester, 'Créer');

      expect(find.byType(RecurringEditor), findsNothing);
      final rule = await _rule(tester, app, 'Salle de sport');
      final snapshot = await _snapshot(tester, app);
      expect(snapshot.envelope(rule.envelopeId)!.name, 'Courses');
      expect(rule.frequency, RecurrenceFrequency.monthly);
      expect(rule.dayOfMonth, 31);
      expect(rule.monthOfYear, isNull);
      expect(rule.pricingMode, PricingMode.fixed);
      expect(rule.startDate, d('2026-11-30'));
      expect(rule.endDate, d('2026-11-30'));
      expect(_prices(rule), [(d('2026-11-30'), eur(29.90))]);
    });

    testWidgets('yearly, fixed price, no end date: by its next date', (
      tester,
    ) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      await _openRecurring(tester);
      await _newPayment(tester, 'Assurance');
      await _typePrice(tester, '300');
      await tapVisible(tester, _inEditor(find.text('Loyer')));
      await tapVisible(tester, find.text('Annuel'));
      await tapVisible(tester, find.widgetWithText(ChoiceChip, '3'));
      await tapVisible(tester, find.widgetWithText(ChoiceChip, 'mars'));
      await _save(tester, 'Créer');

      final rule = await _rule(tester, app, 'Assurance');
      expect(rule.frequency, RecurrenceFrequency.yearly);
      expect(rule.dayOfMonth, 3);
      expect(rule.monthOfYear, 3);
      expect(rule.pricingMode, PricingMode.fixed);
      expect(rule.startDate, d('2027-03-03'));
      expect(rule.endDate, isNull);
      expect(_prices(rule), [(d('2027-03-03'), eur(300))]);

      expect(find.text('3 mars'), findsOneWidget);
      double y(String name) => tester.getTopLeft(find.text(name)).dy;
      expect(y('Netflix') < y('Assurance'), isTrue);
      expect(find.text('Chaque année le 3 mars · Loyer'), findsOneWidget);
    });

    testWidgets('monthly, month by month', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      await _openRecurring(tester);
      await _newPayment(tester, 'Électricité');
      await tapVisible(tester, find.text('Mois par mois'));

      // One month to start with, the month of the period's start.
      Finder monthAmounts() => find.descendant(
        of: find.byType(AmountField),
        matching: find.byType(TextFormField),
      );
      expect(monthAmounts(), findsOneWidget);
      await tester.enterText(monthAmounts().at(0), '80');
      await tapVisible(tester, find.text('Ajouter un mois'));
      await tester.enterText(monthAmounts().at(1), '95');
      await tapVisible(tester, _inEditor(find.text('Loyer')));
      await tapVisible(tester, find.widgetWithText(ChoiceChip, '15'));
      await _save(tester, 'Créer');

      final rule = await _rule(tester, app, 'Électricité');
      expect(rule.frequency, RecurrenceFrequency.monthly);
      expect(rule.dayOfMonth, 15);
      expect(rule.pricingMode, PricingMode.perMonth);
      expect(rule.startDate, d('2026-12-15'));
      expect(rule.endDate, isNull);
      expect(_prices(rule), [
        (d('2026-11-01'), eur(80)),
        (d('2026-12-01'), eur(95)),
      ]);
    });

    testWidgets('R26: an envelope is required', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());
      await _openRecurring(tester);
      await _newPayment(tester, 'Salle de sport');
      await _typePrice(tester, '29,90');
      await _save(tester, 'Créer');

      expect(find.byType(RecurringEditor), findsOneWidget);
      expect(find.text('Choisissez une enveloppe'), findsOneWidget);
    });

    testWidgets('R27: a new fixed price, from the next payment', (
      tester,
    ) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      await _openRecurring(tester);
      await tester.tap(find.text('Netflix'));
      await settle(tester);

      expect(find.text('Modifier le prélèvement'), findsOneWidget);
      expect(find.text('Nouveau prix à partir du'), findsNothing);
      await _typePrice(tester, '17,99');
      await tester.pump();
      expect(find.text('Nouveau prix à partir du'), findsOneWidget);
      await _save(tester, 'Enregistrer');

      final rule = await _rule(tester, app, 'Netflix');
      expect(rule.endDate, isNull);
      expect(_prices(rule), [
        (d('2026-01-01'), eur(15.99)),
        (d('2026-12-05'), eur(17.99)),
      ]);
    });

    testWidgets('an end date is kept, and can be removed', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      final netflix = await _rule(tester, app, 'Netflix');
      await tester.runAsync(
        () => app.repository.saveRecurringRule(
          RecurringRuleDraft(
            id: netflix.id,
            name: netflix.name,
            envelopeId: netflix.envelopeId,
            frequency: netflix.frequency,
            dayOfMonth: netflix.dayOfMonth,
            startDate: netflix.startDate,
            endDate: d('2027-06-30'),
            prices: netflix.prices.changes,
          ),
        ),
      );
      await _openRecurring(tester);

      await tester.tap(find.text('Netflix'));
      await settle(tester);
      expect(find.text('30 juin 2027'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nom'),
        'Netflix Premium',
      );
      await _save(tester, 'Enregistrer');
      var rule = await _rule(tester, app, 'Netflix Premium');
      expect(rule.endDate, d('2027-06-30'));
      // Saved again after the payment of 5 December: it starts after it
      // (unchanged rule of the repository).
      expect(rule.startDate, d('2027-01-01'));
      expect(_prices(rule), _prices(netflix));

      await tester.tap(find.text('Netflix Premium'));
      await settle(tester);
      await tapVisible(tester, _inEditor(find.byTooltip('Retirer')));
      expect(find.text('Aucun'), findsOneWidget);
      await _save(tester, 'Enregistrer');
      rule = await _rule(tester, app, 'Netflix Premium');
      expect(rule.endDate, isNull);
    });

    testWidgets('R28: delete, with the confirmation of today', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      await _openRecurring(tester);
      await tester.tap(find.text('Netflix'));
      await settle(tester);

      await tapVisible(tester, find.text('Supprimer le paiement récurrent'));
      expect(find.text('Supprimer « Netflix » ?'), findsOneWidget);
      expect(
        find.text(
          'Plus aucun prélèvement ne sera ajouté. Ceux déjà passés restent '
          'dans leur enveloppe.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
      await settle(tester);

      expect(find.byType(RecurringEditor), findsNothing);
      expect((await _snapshot(tester, app)).data.recurringRules, isEmpty);
      expect(find.text('Aucun prélèvement récurrent'), findsOneWidget);
    });

    testWidgets('an archived envelope is the chosen tile, last', (
      tester,
    ) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      final netflix = await _rule(tester, app, 'Netflix');
      await tester.runAsync(
        () => app.repository.archiveEnvelope(
          netflix.envelopeId,
          on: d('2026-11-28'),
        ),
      );
      await _openRecurring(tester);
      await tester.tap(find.text('Netflix'));
      await settle(tester);

      final picker = tester.widget<EnvelopePicker>(find.byType(EnvelopePicker));
      expect(picker.envelopes.last.id, netflix.envelopeId);
      expect(picker.selected, netflix.envelopeId);
    });

    testWidgets("opens from an envelope's screen", (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());
      await tester.tap(find.text('Abonnements TV'));
      await settle(tester);

      await tapVisible(tester, find.text('Le 5 de chaque mois'));
      expect(find.byType(RecurringEditor), findsOneWidget);
      expect(find.text('Modifier le prélèvement'), findsOneWidget);
    });
  });
}
