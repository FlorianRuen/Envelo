// Spec 0004, R13 to R20: adding and editing an expense.
import 'package:envelo/src/features/envelopes/envelope_screen.dart';
import 'package:envelo/src/shell/floating_nav_bar.dart';
import 'package:envelo/src/theme/app_theme.dart';
import 'package:envelo/src/widgets/amount_keypad.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Future<TestApp> openAddExpense(WidgetTester tester) async {
  setLargeScreen(tester);
  final app = await pumpApp(tester, plan: samplePlan());
  await tester.tap(find.byType(MainActionButton));
  await settle(tester);
  return app;
}

Color? colourOf(WidgetTester tester, Finder text) =>
    tester.widget<Text>(text).style?.color;

FilledButton mainButton(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byType(FilledButton));

void main() {
  testWidgets('R14, R19: the button shows the amount, and waits for one', (
    tester,
  ) async {
    await openAddExpense(tester);
    expect(mainButton(tester).onPressed, isNull);

    await typeOnKeypad(tester, '23,4');
    expect(findAmount('Ajouter 23,40 €'), findsOneWidget);
    expect(mainButton(tester).onPressed, isNotNull);

    await typeOnKeypad(tester, '<<<<');
    expect(mainButton(tester).onPressed, isNull);
  });

  testWidgets('R15: what will be left, in the colour of the status', (
    tester,
  ) async {
    await openAddExpense(tester);
    final colors = Theme.of(tester.element(find.byType(AmountKeypad)))
        .extension<BudgetColors>()!;

    // Groceries: 200 €, nothing spent yet.
    await tester.tap(find.text('Courses'));
    await tester.pump();
    final effect = findAmount('dans Courses');
    expect(findAmount('Il restera 200,00 € dans Courses'), findsOneWidget);
    expect(colourOf(tester, effect), colors.onTrack);

    await typeOnKeypad(tester, '170');
    expect(findAmount('Il restera 30,00 € dans Courses'), findsOneWidget);
    expect(colourOf(tester, effect), colors.nearLimit);

    await typeOnKeypad(tester, '<<<250');
    final over = findAmount('Courses dépassera de 50,00 €');
    expect(over, findsOneWidget);
    expect(colourOf(tester, over), colors.overspent);

    // A refund gives money back.
    await tester.tap(find.text('Remboursement'));
    await tester.pump();
    expect(findAmount('Il restera 450,00 € dans Courses'), findsOneWidget);
  });

  testWidgets('R17: yesterday, in one tap', (tester) async {
    final app = await openAddExpense(tester);
    await typeOnKeypad(tester, '8');
    await tester.tap(find.text('Courses'));
    await tester.tap(find.text('Hier'));
    await tester.tap(findAmount('Ajouter 8,00 €'));
    await settle(tester);

    final snapshot = (await tester.runAsync(app.repository.loadSnapshot))!;
    final added = snapshot.data.transactions.singleWhere(
      (t) => t.recurringRuleId == null,
    );
    expect(added.date, testToday.addDays(-1));
    expect(added.amount, eur(8));
  });

  testWidgets('R18: the note hides the keypad while it is typed', (
    tester,
  ) async {
    final app = await openAddExpense(tester);
    await typeOnKeypad(tester, '5');
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(find.byType(AmountKeypad), findsNothing);

    await tester.enterText(find.byType(TextField), 'Boulangerie');
    await tester.tap(find.text('Courses'));
    await tester.pump();
    expect(find.byType(AmountKeypad), findsOneWidget);
    await tester.tap(findAmount('Ajouter 5,00 €'));
    await settle(tester);

    final snapshot = (await tester.runAsync(app.repository.loadSnapshot))!;
    expect(
      snapshot.data.transactions.map((t) => t.description),
      contains('Boulangerie'),
    );
  });

  testWidgets('R14: a hardware keyboard types the amount too', (tester) async {
    await openAddExpense(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.sendKeyEvent(LogicalKeyboardKey.comma);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit5);
    await tester.pump();
    expect(findAmount('Ajouter 4,50 €'), findsOneWidget);
  });

  testWidgets('R16: opened from an envelope, it is chosen', (tester) async {
    setLargeScreen(tester);
    await pumpApp(tester, plan: samplePlan());
    // Groceries' screen (spec 0008, R14), then "+" at the top.
    await tester.tap(find.text('Courses'));
    await settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(EnvelopeScreen),
        matching: find.byTooltip('Nouvelle dépense'),
      ),
    );
    await settle(tester);
    expect(findAmount('Il restera 200,00 € dans Courses'), findsOneWidget);
  });

  testWidgets('R20: editing counts the transaction once, and can delete '
      'it', (tester) async {
    setLargeScreen(tester);
    final app = await pumpApp(tester, plan: samplePlan());
    await tester.tap(navItem('Transactions'));
    await settle(tester);
    await tester.tap(find.text('Netflix'));
    await settle(tester);

    expect(find.text('Modifier la transaction'), findsOneWidget);
    expect(findAmount('15,99 €', exact: true), findsOneWidget);
    // 100 € for TV subscriptions, Netflix 15.99 € already in it.
    expect(
      findAmount('Il restera 84,01 € dans Abonnements TV'),
      findsOneWidget,
    );
    await typeOnKeypad(tester, '<<<<<20');
    expect(
      findAmount('Il restera 80,00 € dans Abonnements TV'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Supprimer'));
    await settle(tester);
    expect(find.text('Transaction supprimée'), findsOneWidget);
    Future<List<Transaction>> stored() async =>
        (await tester.runAsync(app.repository.loadSnapshot))!.data.transactions;
    expect(await stored(), isEmpty);

    await tester.tap(find.widgetWithText(SnackBarAction, 'Annuler'));
    await settle(tester);
    expect((await stored()).single.amount, eur(15.99));
  });
}
