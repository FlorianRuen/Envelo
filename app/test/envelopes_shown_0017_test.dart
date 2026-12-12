// Spec 0017, part 2: Home shows the envelopes used in the period (R16,
// R17), Envelopes lists the others under "No amount" (R18), the pickers
// list the used envelopes first (R19). Seen on 7 December 2026, periods
// from the 1st.
import 'package:envelo/src/features/envelopes/envelope_screen.dart';
import 'package:envelo/src/features/envelopes/envelopes_screen.dart';
import 'package:envelo/src/features/home/home_screen.dart';
import 'package:envelo/src/features/recurring/recurring_editor.dart';
import 'package:envelo/src/shell/floating_nav_bar.dart';
import 'package:envelo/src/widgets/envelope_card.dart';
import 'package:envelo/src/widgets/envelope_picker.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// Sam's budget: Rent 800 €, Gifts at 0 €, Groceries 400 €, Pets at 0 €,
/// Insurance at 0 € with an Allianz of 42.60 € due on the 9th, Misc at 0 €.
SetupPlan samPlan() => SetupPlan(
  currency: Currency.eur,
  periodStartDay: 1,
  defaultEnvelopeName: 'Misc',
  members: [
    MemberDraft(
      name: 'Sam',
      incomes: [IncomeDraft(label: 'Salary', amount: eur(2400), payDay: 1)],
    ),
  ],
  envelopes: [
    EnvelopeDraft(name: 'Rent', allocation: eur(800), icon: 'home'),
    EnvelopeDraft(name: 'Gifts', allocation: eur(0), icon: 'gifts'),
    EnvelopeDraft(name: 'Groceries', allocation: eur(400), icon: 'groceries'),
    EnvelopeDraft(name: 'Pets', allocation: eur(0), icon: 'pets'),
    EnvelopeDraft(name: 'Insurance', allocation: eur(0), icon: 'insurance'),
  ],
  recurringRules: [
    RecurringRuleDraft(
      name: 'Allianz',
      envelopeName: 'Insurance',
      frequency: RecurrenceFrequency.monthly,
      dayOfMonth: 9,
      prices: [Effective(d('2026-01-01'), eur(42.6))],
    ),
  ],
);

/// A 45 € gift on [date].
Future<void> Function(BudgetRepository) gift(String date) =>
    (repository) async {
      final snapshot = (await repository.loadSnapshot())!;
      final gifts = snapshot.data.envelopes.firstWhere(
        (e) => e.name == 'Gifts',
      );
      await repository.addTransaction(
        date: d(date),
        amount: eur(45),
        envelopeId: gifts.id,
      );
    };

Future<TestApp> pumpSam(
  WidgetTester tester, {
  Future<void> Function(BudgetRepository)? seed,
}) {
  setLargeScreen(tester);
  return pumpApp(tester, plan: samPlan(), locale: 'en', seed: seed);
}

/// The names of Home's envelope cards, in their order.
List<String> homeCards(WidgetTester tester) => [
  for (final card in tester.widgetList<EnvelopeCard>(
    find.descendant(
      of: find.byType(HomeScreen),
      matching: find.byType(EnvelopeCard),
    ),
  ))
    card.summary.envelope.name,
];

Future<void> openEnvelopes(WidgetTester tester) async {
  await tester.tap(navItem('Envelopes'));
  await settle(tester);
}

/// The names of the picker's tiles, in their order.
List<String> pickerTiles(WidgetTester tester) {
  final picker = find.byType(EnvelopePicker);
  final names = <String>[];
  for (final name in [
    'Rent',
    'Gifts',
    'Groceries',
    'Pets',
    'Insurance',
    'Misc',
  ]) {
    final tile = find.descendant(of: picker, matching: find.text(name));
    if (tile.evaluate().isNotEmpty) names.add(name);
  }
  names.sort(
    (a, b) => tester
        .getTopLeft(find.descendant(of: picker, matching: find.text(a)))
        .dx
        .compareTo(
          tester
              .getTopLeft(find.descendant(of: picker, matching: find.text(b)))
              .dx,
        ),
  );
  return names;
}

void main() {
  group('Home (R16, R17; AC15)', () {
    testWidgets('only the envelopes used: an amount, a payment due, Misc', (
      tester,
    ) async {
      await pumpSam(tester);
      expect(homeCards(tester), ['Rent', 'Groceries', 'Insurance', 'Misc']);
      // The totals are those of every envelope: 1,200 € allocated.
      expect(findAmount('of €1,200.00 in envelopes'), findsOneWidget);
    });

    testWidgets('a gift in Gifts at 0 € shows it on Home, over', (
      tester,
    ) async {
      await pumpSam(tester, seed: gift('2026-12-07'));
      expect(homeCards(tester), [
        'Rent',
        'Gifts',
        'Groceries',
        'Insurance',
        'Misc',
      ]);
      // Not used in January: back off Home.
      await tester.tap(find.byTooltip('Next period'));
      await settle(tester);
      expect(homeCards(tester), ['Rent', 'Groceries', 'Insurance', 'Misc']);
    });
  });

  group('Envelopes (R18, R20; AC16)', () {
    testWidgets('the used envelopes, then No amount with its line and the '
        'others, then Archived', (tester) async {
      await pumpSam(
        tester,
        seed: (repository) async {
          final snapshot = (await repository.loadSnapshot())!;
          final pets = snapshot.data.envelopes.firstWhere(
            (e) => e.name == 'Pets',
          );
          await repository.archiveEnvelope(pets.id, on: d('2026-12-01'));
        },
      );
      await openEnvelopes(tester);

      final screen = find.byType(EnvelopesScreen);
      Finder inScreen(Finder finder) =>
          find.descendant(of: screen, matching: finder);
      expect(inScreen(find.text('NO AMOUNT')), findsOneWidget);
      expect(
        inScreen(
          find.text('Not on Home until they get an amount or an expense.'),
        ),
        findsOneWidget,
      );
      double top(String text) =>
          tester.getTopLeft(inScreen(find.text(text))).dy;
      expect(top('Rent'), lessThan(top('Groceries')));
      expect(top('Insurance'), lessThan(top('NO AMOUNT')));
      expect(top('Misc'), lessThan(top('NO AMOUNT')));
      expect(top('Gifts'), greaterThan(top('NO AMOUNT')));
      expect(top('ARCHIVED · 1'), greaterThan(top('Gifts')));
      // Pets, archived, is never under No amount (R20).
      expect(inScreen(find.text('Pets')), findsNothing);
      // Gifts: "€0.00 per period", no amount left, no gauge.
      final giftsRow = find.ancestor(
        of: inScreen(find.text('Gifts')),
        matching: find.byType(ListTile),
      );
      expect(
        find.descendant(of: giftsRow, matching: findAmount('€0.00 per period')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: giftsRow, matching: findAmount('left')),
        findsNothing,
      );

      await tester.tap(inScreen(find.text('Gifts')));
      await settle(tester);
      expect(find.byType(EnvelopeScreen), findsOneWidget);
    });

    testWidgets('no No amount group when every envelope is used', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan(), locale: 'en');
      await openEnvelopes(tester);
      expect(find.text('NO AMOUNT'), findsNothing);
    });

    testWidgets('reordering the used envelopes leaves the others in their '
        'places', (tester) async {
      final app = await pumpSam(tester);
      await openEnvelopes(tester);

      // Groceries up: Groceries, Rent, Insurance, Misc among the places of
      // the used envelopes; Gifts and Pets stay second and fourth.
      final row = tester.widget<Semantics>(
        find
            .ancestor(
              of: find.descendant(
                of: find.byType(EnvelopesScreen),
                matching: find.text('Groceries'),
              ),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Semantics &&
                    w.properties.customSemanticsActions != null,
              ),
            )
            .first,
      );
      row.properties.customSemanticsActions!.entries
          .firstWhere((e) => e.key.label == 'Move up')
          .value();
      await settle(tester);

      final snapshot = (await tester.runAsync(app.repository.loadSnapshot))!;
      final order = [...snapshot.data.envelopes]
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      expect(order.map((e) => e.name), [
        'Groceries',
        'Gifts',
        'Rent',
        'Pets',
        'Insurance',
        'Misc',
      ]);
    });

    test('orderKeepingPlaces', () {
      expect(orderKeepingPlaces(['a', 'b', 'c'], ['c', 'a']), ['c', 'b', 'a']);
      expect(orderKeepingPlaces(['a', 'b', 'c', 'd'], ['a', 'c', 'd']), [
        'a',
        'b',
        'c',
        'd',
      ]);
    });
  });

  group('pickers (R19; AC17)', () {
    testWidgets('add expense: the used envelopes first; one not used reads '
        'No amount', (tester) async {
      await pumpSam(tester);
      await tester.tap(find.byType(MainActionButton));
      await settle(tester);

      expect(pickerTiles(tester), [
        'Rent',
        'Groceries',
        'Insurance',
        'Misc',
        'Gifts',
        'Pets',
      ]);
      final picker = find.byType(EnvelopePicker);
      final gifts = find.ancestor(
        of: find.descendant(of: picker, matching: find.text('Gifts')),
        matching: find.byType(Column),
      );
      expect(
        find.descendant(of: gifts.first, matching: find.text('No amount')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: picker, matching: find.text('No amount')),
        findsNWidgets(2),
      );
    });

    testWidgets('the recurring payment editor: the same order', (tester) async {
      await pumpSam(tester);
      await tester.tap(navItem('Recurring'));
      await settle(tester);
      await tester.tap(find.byTooltip('New recurring payment'));
      await settle(tester);
      expect(find.byType(RecurringEditor), findsOneWidget);
      expect(pickerTiles(tester), [
        'Rent',
        'Groceries',
        'Insurance',
        'Misc',
        'Gifts',
        'Pets',
      ]);
    });
  });

  group('200 % text (AC20)', () {
    testWidgets('Home and Envelopes', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpSam(tester);
      expect(tester.takeException(), isNull);
      await openEnvelopes(tester);
      await tester.scrollUntilVisible(find.text('Gifts'), 200);
      expect(tester.takeException(), isNull);
      expect(find.text('NO AMOUNT'), findsOneWidget);
    });
  });
}
