// Spec 0008, part 3: Household and income, and the income editor.
import 'package:envelo/src/features/household/income_editor.dart';
import 'package:envelo/src/widgets/large_amount_field.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Future<BudgetSnapshot> _snapshot(WidgetTester tester, TestApp app) async =>
    (await tester.runAsync(app.repository.loadSnapshot))!;

/// Home → Settings → the household card's "Edit".
Future<void> _openHousehold(WidgetTester tester) async {
  await openSettingsFromHome(tester, 'Réglages');
  await tester.tap(find.text('Modifier'));
  await settle(tester);
  expect(find.text('Foyer et revenus'), findsOneWidget);
}

Finder _card(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(Card));

Finder _inCard(String title, Finder finder) =>
    find.descendant(of: _card(title), matching: finder);

Finder _inEditor(Finder finder) =>
    find.descendant(of: find.byType(IncomeEditor), matching: finder);

Finder _amountField(int index) => find
    .descendant(
      of: find.byType(LargeAmountField),
      matching: find.byType(TextFormField),
    )
    .at(index);

Future<void> _tapInEditor(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(_inEditor(finder));
  await tester.pumpAndSettle();
  await tester.tap(_inEditor(finder));
  await settle(tester);
}

/// The first name dialog: types [name] and saves.
Future<void> _typeName(WidgetTester tester, String name) async {
  await tester.enterText(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    ),
    name,
  );
  await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
  await settle(tester);
}

void main() {
  testWidgets('R29 to R31: the income of the period, one card per person', (
    tester,
  ) async {
    setLargeScreen(tester);
    await pumpApp(tester, plan: samplePlan());
    await _openHousehold(tester);

    // R29: back, "+" to add a person; no floating button.
    expect(find.byTooltip('Retour'), findsOneWidget);
    expect(find.byTooltip('Ajouter une personne'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
    // R31: the income of the period, as envelo_core computes it.
    expect(find.text('REVENUS DE LA PÉRIODE'), findsOneWidget);
    expect(findAmount('2 000,00 €'), findsNWidgets(2));
    // R30: Florian's card, with the salary paid on the 28th.
    expect(_inCard('Florian', find.text('Modifier')), findsOneWidget);
    expect(_inCard('Florian', find.text('Salaire')), findsOneWidget);
    expect(_inCard('Florian', find.text('versé le 28')), findsOneWidget);
    expect(_inCard('Florian', find.text('Ajouter un revenu')), findsOneWidget);
    // No income of no one in particular: no card for them.
    expect(find.text('Personne en particulier'), findsNothing);
  });

  testWidgets('R29, R30: add, rename and remove a person', (tester) async {
    setLargeScreen(tester);
    final app = await pumpApp(tester, plan: samplePlan());
    await _openHousehold(tester);

    await tester.tap(find.byTooltip('Ajouter une personne'));
    await settle(tester);
    await _typeName(tester, 'Sam');
    expect(_inCard('Sam', find.text('Ajouter un revenu')), findsOneWidget);

    await tester.tap(_inCard('Sam', find.text('Modifier')));
    await settle(tester);
    await _typeName(tester, 'Lou');
    expect(find.text('Sam'), findsNothing);
    expect(find.text('Lou'), findsOneWidget);

    await tester.tap(_inCard('Lou', find.text('Modifier')));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Retirer'));
    await settle(tester);
    expect(find.text('Lou'), findsNothing);
    expect((await _snapshot(tester, app)).members.map((m) => m.name), [
      'Florian',
    ]);
  });

  testWidgets('removing the last person leaves the incomes under '
      '"No one in particular"', (tester) async {
    setLargeScreen(tester);
    await pumpApp(tester, plan: samplePlan());
    await _openHousehold(tester);

    await tester.tap(_inCard('Florian', find.text('Modifier')));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Retirer'));
    await settle(tester);

    expect(find.text('Florian'), findsNothing);
    final card = 'Personne en particulier';
    expect(_inCard(card, find.text('Salaire')), findsOneWidget);
    // Not a person: nothing to rename or remove.
    expect(_inCard(card, find.text('Modifier')), findsNothing);
    expect(_inCard(card, find.text('Ajouter un revenu')), findsOneWidget);
  });

  testWidgets('R32: add an income to a person, with its pay day', (
    tester,
  ) async {
    setLargeScreen(tester);
    final app = await pumpApp(tester, plan: samplePlan());
    await _openHousehold(tester);

    await tester.tap(_inCard('Florian', find.text('Ajouter un revenu')));
    await settle(tester);
    // Full height, above the navigation.
    expect(find.byType(IncomeEditor), findsOneWidget);
    expect(_inEditor(find.text('Ajouter un revenu')), findsOneWidget);
    expect(_inEditor(find.text('PAR MOIS')), findsOneWidget);
    expect(_inEditor(find.text('Ne plus compter ce revenu')), findsNothing);

    await tester.enterText(
      _inEditor(find.widgetWithText(TextFormField, 'Nom')),
      'Prime',
    );
    await tester.enterText(_amountField(0), '300');
    await _tapInEditor(tester, find.widgetWithText(ChoiceChip, '5'));
    await _tapInEditor(tester, find.text('Créer'));

    expect(find.byType(IncomeEditor), findsNothing);
    expect(_inCard('Florian', find.text('Prime')), findsOneWidget);
    expect(_inCard('Florian', find.text('versé le 5')), findsOneWidget);
    expect(findAmount('2 300,00 €'), findsOneWidget);
    final snapshot = await _snapshot(tester, app);
    final prime = snapshot.data.incomes.singleWhere((i) => i.label == 'Prime');
    expect(prime.memberId, snapshot.members.single.id);
    expect(prime.payDay, 5);
  });

  testWidgets('R30, R32: edit an income: received this period, raise, '
      'pay day not set', (tester) async {
    setLargeScreen(tester);
    final app = await pumpApp(tester, plan: samplePlan());
    await _openHousehold(tester);

    await tester.tap(_inCard('Florian', find.text('Salaire')));
    await settle(tester);
    expect(_inEditor(find.text('Modifier le revenu')), findsOneWidget);
    expect(find.text('2000'), findsOneWidget);

    await tester.enterText(_amountField(1), '2150');
    await _tapInEditor(
      tester,
      find.widgetWithText(ChoiceChip, 'Non renseigné'),
    );
    await _tapInEditor(tester, find.text('Enregistrer'));

    expect(_inCard('Florian', findAmount('Reçu 2 150,00 €')), findsOneWidget);
    expect(_inCard('Florian', find.textContaining('versé le')), findsNothing);
    // The planned amount on the row, what was received in the total.
    expect(findAmount('2 000,00 €', exact: true), findsOneWidget);
    expect(findAmount('2 150,00 €', exact: true), findsOneWidget);

    // A raise: from the current period (28 November) on.
    await tester.tap(_inCard('Florian', find.text('Salaire')));
    await settle(tester);
    await tester.enterText(_amountField(0), '2100');
    await _tapInEditor(tester, find.text('Enregistrer'));
    expect(findAmount('2 100,00 €', exact: true), findsOneWidget);
    final snapshot = await _snapshot(tester, app);
    final salary = snapshot.data.incomes.single;
    expect(salary.payDay, isNull);
    expect([
      for (final a in snapshot.data.incomeAmounts)
        if (a.incomeId == salary.id) (a.from, a.amount),
    ], contains((d('2026-11-28'), eur(2100))));
  });

  testWidgets('R32: stop counting an income', (tester) async {
    setLargeScreen(tester);
    final app = await pumpApp(tester, plan: samplePlan());
    await _openHousehold(tester);

    await tester.tap(_inCard('Florian', find.text('Salaire')));
    await settle(tester);
    await _tapInEditor(tester, find.text('Ne plus compter ce revenu'));

    expect(find.byType(IncomeEditor), findsNothing);
    expect(find.text('Salaire'), findsNothing);
    expect(findAmount('0,00 €'), findsOneWidget);
    expect(
      (await _snapshot(tester, app)).data.incomes.single.archivedOn,
      d('2026-11-28'),
    );
  });

  testWidgets('long names: two lines, then an ellipsis', (tester) async {
    setLargeScreen(tester);
    final long = 'Marie-Charlotte-Alexandrine ' * 6;
    await pumpApp(tester, plan: samplePlan(otherMembers: [long.trim()]));
    await _openHousehold(tester);

    final name = tester.widget<Text>(find.text(long.trim()));
    expect(name.maxLines, 2);
    expect(name.overflow, TextOverflow.ellipsis);
    expect(tester.takeException(), isNull);
  });
}
