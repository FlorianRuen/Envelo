// Spec 0017, part 3: every envelope can be chosen in the import (#131),
// step 3 without switches, recurring payees out of To check (#132), on the
// quick start and the review from Settings. Every label, amount and
// reference is invented (ADR 0009).
import 'package:envelo/src/features/import/review_screen.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';
import 'import_test.dart' show allocated, openBankExport, paste, snapshotOf;

/// Alex's November (the spec's first example), Crédit Mutuel-like.
const alexNovember =
    'Date;Libellé;Débit;Crédit\n'
    '02/11/2026;PRLV SEPA FONCIA GESTION LOYER NOV;-780,00;\n'
    '03/11/2026;PRLV SEPA HABITAT PROTECT 0042;-24,10;\n'
    '06/11/2026;PRLV SEPA ALLIANZ IARD ECH/061126;-42,60;\n'
    '12/11/2026;GARAGE DUPONT 11/11 CARTE X482;-186,00;\n'
    '20/11/2026;INTERFLORA 19/11 CARTE X482;-45,00;\n'
    '27/11/2026;VIR ACME SAS SALAIRE NOVEMBRE;;2410,00\n';

/// Sam's budget (the spec's second example), from the 1st.
SetupPlan samsBudget() => SetupPlan(
  currency: Currency.eur,
  periodStartDay: 1,
  defaultEnvelopeName: 'Misc',
  defaultAllocation: eur(50),
  members: [
    MemberDraft(
      name: 'Sam',
      incomes: [IncomeDraft(label: 'Salary', amount: eur(2400), payDay: 28)],
    ),
  ],
  envelopes: [
    EnvelopeDraft(name: 'Rent', allocation: eur(800), icon: 'home'),
    EnvelopeDraft(name: 'Groceries', allocation: eur(400), icon: 'groceries'),
    EnvelopeDraft(name: 'Transport', allocation: eur(60), icon: 'transport'),
    EnvelopeDraft(name: 'Energy', allocation: eur(80), icon: 'energy'),
    EnvelopeDraft(
      name: 'Internet & phone',
      allocation: eur(40),
      icon: 'internet',
    ),
    EnvelopeDraft(
      name: 'Subscriptions',
      allocation: eur(20),
      icon: 'subscriptions',
    ),
    EnvelopeDraft(name: 'Health', allocation: eur(30), icon: 'health'),
  ],
  recurringRules: [
    RecurringRuleDraft(
      name: 'Netflix',
      envelopeName: 'Subscriptions',
      frequency: RecurrenceFrequency.monthly,
      dayOfMonth: 5,
      startDate: d('2026-01-05'),
      prices: [Effective(d('2026-01-05'), eur(15.99))],
    ),
  ],
);

/// Sam's export, 1 September to 30 November 2026.
final samsExport = StringBuffer('Date;Libellé;Débit;Crédit\n')
  ..writeAll([
    for (final month in ['09', '10', '11']) ...[
      '05/$month/2026;PRLV SEPA NETFLIX.COM;-15,99;\n',
      '05/$month/2026;PRLV SEPA STREAMLY FR;-1,99;\n',
    ],
    '12/11/2026;GARAGE DUPONT 11/11 CARTE X482;-186,00;\n',
    '20/11/2026;INTERFLORA 19/11 CARTE X482;-45,00;\n',
    '30/11/2026;BOULANGERIE DU MARCHE;-9,80;\n',
  ]);

Future<void> next(WidgetTester tester, [String label = 'Next']) async {
  await tester.tap(find.widgetWithText(FilledButton, label));
  await settle(tester);
}

Future<void> scrollTo(WidgetTester tester, Finder finder, {bool up = false}) =>
    tester.scrollUntilVisible(
      finder,
      up ? -200 : 200,
      scrollable: find.byType(Scrollable).first,
    );

Finder inSheet(Finder finder) =>
    find.descendant(of: find.byType(BottomSheet), matching: finder);

Finder chip(String name) => inSheet(find.widgetWithText(ChoiceChip, name));

/// The tiles of the open sheet, in reading order: those used, then, after
/// "NO AMOUNT", the others.
({List<String> used, List<String> notUsed}) sheetTiles(WidgetTester tester) {
  final tiles =
      [
        for (final element in inSheet(find.byType(ChoiceChip)).evaluate())
          (
            name: ((element.widget as ChoiceChip).label as Text).data ?? '',
            at: tester.getTopLeft(find.byWidget(element.widget)),
          ),
      ]..sort((a, b) {
        final byRow = a.at.dy.compareTo(b.at.dy);
        return byRow != 0 ? byRow : a.at.dx.compareTo(b.at.dx);
      });
  final label = tester.getTopLeft(inSheet(find.text('NO AMOUNT'))).dy;
  return (
    used: [
      for (final t in tiles)
        if (t.at.dy < label) t.name,
    ],
    notUsed: [
      for (final t in tiles)
        if (t.at.dy > label) t.name,
    ],
  );
}

/// The Recurring row of [payee].
Finder recurringRow(String payee) => find.ancestor(
  of: find.text(payee),
  matching: find.byType(ImportRecurringTile),
);

Finder recurringCheckbox(String payee) =>
    find.descendant(of: recurringRow(payee), matching: find.byType(Checkbox));

String recurringLines(WidgetTester tester, String payee) =>
    (tester
                .widget<ListTile>(
                  find.descendant(
                    of: recurringRow(payee),
                    matching: find.byType(ListTile),
                  ),
                )
                .subtitle!
            as Text)
        .data!
        .replaceAll(RegExp('[  ]'), ' ');

/// Closes the sheet, tall with every envelope, as Back does.
Future<void> closeSheet(WidgetTester tester) async {
  Navigator.of(tester.element(find.byType(BottomSheet))).pop();
  await settle(tester);
}

/// The amount field of [envelope] in step 3, scrolled into view.
Future<String> fieldText(WidgetTester tester, String envelope) async {
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 5000));
  await tester.pumpAndSettle();
  await scrollTo(tester, find.text(envelope));
  return tester
      .widget<TextField>(
        find
            .descendant(
              of: find.ancestor(
                of: find.text(envelope),
                matching: find.byType(Row),
              ),
              matching: find.byType(TextField),
            )
            .first,
      )
      .controller!
      .text;
}

Future<TestApp> toAlexStep3(WidgetTester tester) async {
  setLargeScreen(tester);
  final app = await pumpApp(tester, locale: 'en');
  await tester.tap(find.text('Start from a bank export'));
  await settle(tester);
  await paste(tester, alexNovember);
  await tester.enterText(find.byType(TextField).first, 'Alex');
  await settle(tester);
  await next(tester);
  await next(tester);
  return app;
}

void main() {
  testWidgets('the quick start example (AC1, AC3 to AC5, AC7, AC9, AC12, '
      'AC19; #131, #132)', (tester) async {
    final app = await toAlexStep3(tester);

    // To check: Garage Dupont only; Habitat Protect is recurring (R9).
    expect(find.text('TO CHECK'), findsOneWidget);
    expect(findAmount('1 line · €186.00'), findsOneWidget);
    expect(find.text('Habitat Protect'), findsNothing);
    expect(find.byType(Switch), findsNothing);

    // Its sheet: the used first, then every other under No amount (R1, R2).
    await tapVisible(tester, find.text('Garage Dupont'));
    final tiles = sheetTiles(tester);
    expect(tiles.used, ['Rent', 'Insurance', 'Gifts', 'Misc']);
    expect(tiles.notUsed, [
      'Groceries',
      'Transport',
      'Outings',
      'Energy',
      'Internet & phone',
      'Subscriptions',
      'Health',
      'Taxes',
      'Savings',
      'Loans and credits',
      'Bank fees',
      'Car',
      'Home',
      'Clothing',
      'Children',
      'Pets',
      'Holidays',
      'Withdrawals',
    ]);
    await tester.tap(chip('Car'));
    await settle(tester);
    await closeSheet(tester);
    expect(find.text('TO CHECK'), findsNothing);

    // Step 3: Car after the templates at 190 € (R3, R5); Misc 30 €.
    await scrollTo(tester, find.text('Car'));
    expect(await fieldText(tester, 'Rent'), '780');
    expect(await fieldText(tester, 'Insurance'), '50');
    expect(await fieldText(tester, 'Gifts'), isEmpty);
    expect(await fieldText(tester, 'Car'), '190');
    expect(
      tester.getTopLeft(find.text('Car')).dy,
      greaterThan(tester.getTopLeft(find.text('Savings')).dy),
    );
    await scrollTo(tester, find.text('Add an envelope'));
    expect(await fieldText(tester, 'Misc'), '30');
    expect(findAmount('€1,360.00 left to allocate'), findsOneWidget);
    await scrollTo(tester, find.text('Groceries'), up: true);
    await tester.enterText(
      find
          .descendant(
            of: find.ancestor(
              of: find.text('Groceries'),
              matching: find.byType(Row),
            ),
            matching: find.byType(TextField),
          )
          .first,
      '350',
    );
    await settle(tester);
    expect(findAmount('€1,010.00 left to allocate'), findsOneWidget);

    // Step 4: the line under the title, the rows with their envelope.
    await next(tester);
    expect(find.text('STEP 4 OF 4'), findsOneWidget);
    expect(
      find.text(
        'A recurring payment is paid from its envelope: its lines already '
        "count in that envelope's amount, nothing is added on top.",
      ),
      findsOneWidget,
    );
    expect(
      recurringLines(tester, 'Allianz Iard'),
      '€42.60 on the 6th of each month\nSeen once in the files\n'
      'In Insurance',
    );
    expect(
      recurringLines(tester, 'Habitat Protect'),
      '€24.10 on the 3rd of each month\nSeen once in the files\n'
      'Envelope to choose · in Misc for now',
    );

    // Habitat Protect's row opens its sheet: Insurance (R10, R14).
    await tester.tap(find.text('Habitat Protect'));
    await settle(tester);
    expect(inSheet(find.text('Habitat Protect')), findsOneWidget);
    await tester.tap(chip('Insurance'));
    await settle(tester);
    await closeSheet(tester);
    expect(
      recurringLines(tester, 'Habitat Protect'),
      endsWith('\nIn Insurance'),
    );
    // The checkboxes tick them.
    await tester.tap(recurringCheckbox('Allianz Iard'));
    await tester.tap(recurringCheckbox('Habitat Protect'));
    await settle(tester);
    await next(tester, 'Start');

    // Start creates the twelve templates, Car and Misc (R4, R14).
    final s = await snapshotOf(tester, app);
    expect(s.data.envelopes, hasLength(14));
    expect(allocated(s, 'Rent'), eur(780));
    expect(allocated(s, 'Groceries'), eur(350));
    expect(allocated(s, 'Insurance'), eur(70));
    expect(allocated(s, 'Car'), eur(190));
    expect(allocated(s, 'Gifts'), eur(0));
    expect(allocated(s, 'Misc'), eur(0));
    final insurance = s.data.envelopes.firstWhere((e) => e.name == 'Insurance');
    expect(
      {for (final r in s.data.recurringRules) r.name: r.envelopeId},
      {'Allianz Iard': insurance.id, 'Habitat Protect': insurance.id},
    );
    final car = s.data.envelopes.firstWhere((e) => e.name == 'Car');
    expect(
      s.payeeRules.map((r) => (r.payeeKey, r.envelopeId)),
      containsAll([
        ('GARAGE DUPONT', car.id),
        ('HABITAT PROTECT', insurance.id),
      ]),
    );
    final summary = BudgetEngine.summarize(
      s.data,
      s.periodOf(testToday),
      today: testToday,
    );
    expect(summary.usedEnvelopes.map((e) => e.envelope.name), [
      'Rent',
      'Groceries',
      'Insurance',
      'Car',
      'Misc',
    ]);
  });

  testWidgets('a choice in step 4 changes step 3; an envelope the import '
      'creates leaves it when nothing goes there any more (R6, R14)', (
    tester,
  ) async {
    await toAlexStep3(tester);
    await next(tester);
    // Garage Dupont is still to check: in Misc.
    await tester.tap(find.text('Put them in Misc'));
    await settle(tester);
    expect(find.text('STEP 4 OF 4'), findsOneWidget);

    // Habitat Protect to Pets: Pets is used by its November line.
    await tester.tap(find.text('Habitat Protect'));
    await settle(tester);
    await tester.tap(chip('Pets'));
    await settle(tester);
    await closeSheet(tester);
    expect(recurringLines(tester, 'Habitat Protect'), endsWith('\nIn Pets'));
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await scrollTo(tester, find.text('Pets'));
    expect(await fieldText(tester, 'Pets'), '30');

    // Back to Misc: Pets leaves step 3.
    await next(tester);
    await tester.tap(find.text('Habitat Protect'));
    await settle(tester);
    await tester.tap(chip('Misc'));
    await settle(tester);
    await closeSheet(tester);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await scrollTo(tester, find.text('Add an envelope'));
    expect(find.text('Pets'), findsNothing);
  });

  group('the review from Settings', () {
    testWidgets('the Settings example (AC2, AC3, AC6, AC7, AC9 to AC11, '
        'AC19; #131, #132)', (tester) async {
      final app = await openBankExport(tester, plan: samsBudget());
      await paste(tester, samsExport.toString());

      // To check: Garage Dupont and the bakery, not Streamly Fr (R9).
      expect(find.text('TO CHECK'), findsOneWidget);
      expect(findAmount('1 line · €186.00'), findsOneWidget);

      // Garage Dupont's sheet: Sam's envelopes, Gifts, then No amount.
      await tapVisible(tester, find.text('Garage Dupont'));
      final tiles = sheetTiles(tester);
      expect(tiles.used, [
        'Rent',
        'Groceries',
        'Transport',
        'Energy',
        'Internet & phone',
        'Subscriptions',
        'Health',
        'Misc',
        'Gifts',
      ]);
      expect(tiles.notUsed, [
        'Taxes',
        'Loans and credits',
        'Insurance',
        'Bank fees',
        'Car',
        'Home',
        'Clothing',
        'Children',
        'Pets',
        'Holidays',
        'Withdrawals',
      ]);
      await tester.tap(chip('Car'));
      await settle(tester);
      await closeSheet(tester);

      // The Recurring group: its line, Streamly Fr in Misc for now.
      await scrollTo(tester, find.text('Streamly Fr'));
      expect(
        find.text(
          'A recurring payment is paid from its envelope: its lines already '
          "count in that envelope's amount, nothing is added on top.",
        ),
        findsOneWidget,
      );
      expect(
        recurringLines(tester, 'Streamly Fr'),
        '€1.99 on the 5th of each month\n'
        'Envelope to choose · in Misc for now',
      );
      expect(
        tester.widget<Checkbox>(recurringCheckbox('Streamly Fr')).value,
        isTrue,
      );
      // Its row opens its sheet: Subscriptions, with "Always for" (R10).
      await tapVisible(tester, find.text('Streamly Fr'));
      expect(inSheet(find.text('Always for Streamly Fr')), findsOneWidget);
      await tester.tap(chip('Subscriptions'));
      await settle(tester);
      await closeSheet(tester);
      expect(
        recurringLines(tester, 'Streamly Fr'),
        endsWith('\nIn Subscriptions'),
      );
      // The checkbox still ticks and unticks (AC9).
      await tester.tap(recurringCheckbox('Streamly Fr'));
      await settle(tester);
      expect(
        tester.widget<Checkbox>(recurringCheckbox('Streamly Fr')).value,
        isFalse,
      );
      await tester.tap(recurringCheckbox('Streamly Fr'));
      await settle(tester);

      // The Envelopes group: Subscriptions 20 € → 20 € (15.99 + 1.99, R11);
      // Car and Gifts without a checkbox (R7).
      await scrollTo(tester, find.text('Subscriptions'), up: true);
      expect(findAmount('€20.00 → €20.00'), findsOneWidget);
      for (final (name, line) in [
        ('Car', 'Create a Car envelope\n€190.00'),
        ('Gifts', 'Create a Gifts envelope\n€0.00 · No line counted'),
      ]) {
        await scrollTo(tester, findAmount(line, exact: true));
        final row = find.ancestor(
          of: findAmount(line, exact: true),
          matching: find.byType(ListTile),
        );
        expect(
          find.descendant(of: row, matching: find.byType(Checkbox)),
          findsNothing,
          reason: name,
        );
      }

      // Apply: the bakery is the only line without an envelope (R13).
      await tester.tap(find.text('Apply'));
      await settle(tester);
      expect(find.text('1 line without an envelope'), findsOneWidget);
      await tester.tap(find.text('Ignore them'));
      await settle(tester);

      final s = await snapshotOf(tester, app);
      expect(allocated(s, 'Car'), eur(190));
      expect(allocated(s, 'Gifts'), eur(0));
      expect(allocated(s, 'Subscriptions'), eur(20));
      final subs = s.data.envelopes.firstWhere(
        (e) => e.name == 'Subscriptions',
      );
      final car = s.data.envelopes.firstWhere((e) => e.name == 'Car');
      expect(
        s.data.recurringRules
            .singleWhere((r) => r.name == 'Streamly Fr')
            .envelopeId,
        subs.id,
      );
      expect(
        s.payeeRules.map((r) => (r.payeeKey, r.envelopeId)),
        containsAll([('STREAMLY FR', subs.id), ('GARAGE DUPONT', car.id)]),
      );
    });

    testWidgets('a recurring payee applied without a choice is in Misc '
        '(AC7)', (tester) async {
      final app = await openBankExport(tester, plan: samsBudget());
      await paste(tester, samsExport.toString());
      await tester.tap(find.text('Put the rest in Misc'));
      await settle(tester);
      await tester.tap(find.text('Apply'));
      await settle(tester);
      final s = await snapshotOf(tester, app);
      final misc = s.data.envelopes.firstWhere((e) => e.isDefault);
      expect(
        s.data.recurringRules
            .singleWhere((r) => r.name == 'Streamly Fr')
            .envelopeId,
        misc.id,
      );
    });

    testWidgets('an envelope the import creates used only by a ticked '
        'recurring payment: listed at 0 € and created (AC5, AC6)', (
      tester,
    ) async {
      const export =
          'Date;Libellé;Débit;Crédit\n'
          '02/10/2026;PRLV SEPA AXA FRANCE IARD;-38,20;\n'
          '04/11/2026;CARREFOUR MARKET PARIS;-64,10;\n'
          '30/11/2026;CARREFOUR MARKET PARIS;-20,00;\n';
      final app = await openBankExport(tester);
      await paste(tester, export);
      const line = 'Create a Insurance envelope\n€0.00 · No line counted';
      expect(findAmount(line, exact: true), findsNothing);
      await scrollTo(tester, find.text('Axa France Iard'));
      await tester.tap(recurringCheckbox('Axa France Iard'));
      await settle(tester);
      await scrollTo(tester, findAmount(line, exact: true), up: true);
      expect(findAmount(line, exact: true), findsOneWidget);
      await tester.tap(find.text('Apply'));
      await settle(tester);

      final s = await snapshotOf(tester, app);
      expect(allocated(s, 'Insurance'), eur(0));
      final insurance = s.data.envelopes.firstWhere(
        (e) => e.name == 'Insurance',
      );
      expect(
        s.data.recurringRules
            .singleWhere((r) => r.name == 'Axa France Iard')
            .envelopeId,
        insurance.id,
      );
    });

    testWidgets('AC20: the review and its sheet at 200 % text', (tester) async {
      await openBankExport(tester, plan: samsBudget());
      await paste(tester, samsExport.toString());
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await settle(tester);
      expect(tester.takeException(), isNull);
      await scrollTo(tester, find.text('Streamly Fr'));
      expect(tester.takeException(), isNull);
      await tapVisible(tester, find.text('Streamly Fr'));
      expect(tester.takeException(), isNull);
      expect(inSheet(find.text('NO AMOUNT')), findsOneWidget);
    });
  });

  testWidgets('AC20: step 3 and step 4 at 200 % text', (tester) async {
    await toAlexStep3(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.widgetWithText(FilledButton, 'Next'));
    await settle(tester);
    await tester.tap(find.text('Put them in Misc'));
    await settle(tester);
    expect(find.text('STEP 4 OF 4'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
