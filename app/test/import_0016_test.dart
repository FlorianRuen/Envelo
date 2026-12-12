// Spec 0016: ignore the rest, insurers, Car, Gifts, health refunds, yearly
// payments, on the review screens. Every label, amount and reference is
// invented (ADR 0009).
import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';
import 'import_test.dart'
    show allocated, november, openBankExport, paste, snapshotOf;

/// Sam's budget (the spec's example): starts on the 1st, with Transport at
/// 60 € and a recurring Netflix at 15.99 € on the 5th, in English.
SetupPlan samsBudget() => SetupPlan(
  currency: Currency.eur,
  periodStartDay: 1,
  defaultEnvelopeName: 'Misc',
  members: [
    MemberDraft(
      name: 'Sam',
      incomes: [IncomeDraft(label: 'Salary', amount: eur(2400), payDay: 28)],
    ),
  ],
  envelopes: [
    EnvelopeDraft(name: 'Rent', allocation: eur(800), icon: 'home'),
    EnvelopeDraft(name: 'Groceries', allocation: eur(300), icon: 'groceries'),
    EnvelopeDraft(name: 'Transport', allocation: eur(60), icon: 'transport'),
    EnvelopeDraft(name: 'Energy', allocation: eur(80), icon: 'energy'),
    EnvelopeDraft(
      name: 'Internet & phone',
      allocation: eur(30),
      icon: 'internet',
    ),
    EnvelopeDraft(
      name: 'Subscriptions',
      allocation: eur(20),
      icon: 'subscriptions',
    ),
    EnvelopeDraft(name: 'Health', allocation: eur(50), icon: 'health'),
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

/// The spec's example: September to November 2026, Crédit Mutuel-like.
final samsExport = StringBuffer('Date;Libellé;Débit;Crédit\n')
  ..writeAll([
    for (final month in ['09', '10'])
      for (final line in [
        '03/$month/2026;PRLV SEPA ALLIANZ IARD ECH/03${month}26;-42,60;\n',
        '05/$month/2026;PRLV SEPA NETFLIX.COM;-15,99;\n',
        '14/$month/2026;PRLV SEPA TOTALENERGIES ELECTRICITE;-74,00;\n',
      ])
        line,
    '02/10/2026;PRLV SEPA MAIF CONTRAT AUTO;-482,30;\n',
    '03/11/2026;PRLV SEPA ALLIANZ IARD ECH/031126;-42,60;\n',
    '05/11/2026;PRLV SEPA NETFLIX.COM;-15,99;\n',
    '06/11/2026;TOTALENERGIES LYON 05/11 CARTE X482;-61,30;\n',
    '08/11/2026;APRR VILLEFRANCHE 07/11 CARTE X482;-18,40;\n',
    '12/11/2026;INDIGO GARE PART DIEU 11/11 CARTE X482;-9,00;\n',
    '14/11/2026;PRLV SEPA TOTALENERGIES ELECTRICITE;-74,00;\n',
    '15/11/2026;PRLV SEPA DIRECTION GENERALE DE SOLDE IMPOT 7740123456;'
        '-312,00;\n',
    '18/11/2026;AMAZON PRIME FR 17/11 CARTE X482;-69,90;\n',
    '20/11/2026;INTERFLORA 19/11 CARTE X482;-45,00;\n',
    '21/11/2026;KIABI LYON 20/11 CARTE X482;-38,97;\n',
    '22/11/2026;PHARMACIE DES HALLES 21/11 CARTE X482;-46,40;\n',
    '24/11/2026;VIR CPAM DU RHONE REMBT SOINS;;17,50\n',
    '25/11/2026;VIR HARMONIE MUTUELLE REMBT TRAITEMENT;;12,00\n',
    '26/11/2026;BOULANGERIE MARTIN 26/11 CARTE X482;-6,20;\n',
    '27/11/2026;LE COMPTOIR 27/11 CARTE X482;-23,00;\n',
    '28/11/2026;VIR ACME SAS SALAIRE NOVEMBRE;;2410,00\n',
  ]);

Future<void> scrollTo(WidgetTester tester, Finder finder, {bool up = false}) =>
    tester.scrollUntilVisible(
      finder,
      up ? -200 : 200,
      scrollable: find.byType(Scrollable).first,
    );

/// The line of an envelope's breakdown, in its sheet.
Finder get sheetLine => find.descendant(
  of: find.byType(BottomSheet),
  matching: find.byType(CheckboxListTile),
);

/// The checkbox of the Recurring row of [payee] (spec 0017, R10).
Finder recurringCheckbox(String payee) => find.descendant(
  of: find.ancestor(of: find.text(payee), matching: find.byType(ListTile)),
  matching: find.byType(Checkbox),
);

/// Closes a sheet.
Future<void> closeSheet(WidgetTester tester) async {
  await tester.tapAt(const Offset(10, 10));
  await settle(tester);
}

void main() {
  testWidgets('the existing budget example: ignore the rest, new envelopes, '
      'refunds, yearly payments, subscriptions (AC1, AC2, AC5 to AC7, AC15, '
      'AC17 to AC21, AC23)', (tester) async {
    final app = await openBankExport(tester, plan: samsBudget());
    await paste(tester, samsExport.toString());

    // To check: two payees; Ignore the rest, then Undo, then again (R1, R3).
    expect(find.text('TO CHECK'), findsOneWidget);
    expect(findAmount('1 line · €23.00'), findsOneWidget);
    expect(findAmount('1 line · €6.20'), findsOneWidget);
    expect(find.text('Put the rest in Misc'), findsOneWidget);
    await tester.tap(find.text('Ignore the rest'));
    await settle(tester);
    expect(find.text('2 lines not counted'), findsOneWidget);
    expect(find.text('TO CHECK'), findsNothing);
    await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
    await settle(tester);
    expect(find.text('TO CHECK'), findsOneWidget);
    await tester.tap(find.text('Ignore the rest'));
    await settle(tester);
    expect(find.text('TO CHECK'), findsNothing);
    ScaffoldMessenger.of(tester.element(find.text('Apply')))
        .removeCurrentSnackBar();
    await settle(tester);

    // The envelopes: those to create, Health with its refunds, Taxes.
    // In the order of R20.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await settle(tester);
    final rows = [
      'Create a Taxes envelope\n€320.00',
      'Create a Insurance envelope\n€50.00',
      'Create a Car envelope\n€90.00',
      'Create a Clothing envelope\n€40.00',
      'Create a Gifts envelope\n€0.00',
    ];
    for (final row in rows) {
      expect(findAmount(row), findsOneWidget);
    }
    final tops = [
      for (final row in rows) tester.getTopLeft(findAmount(row)).dy,
    ];
    expect(tops, [...tops]..sort());
    await scrollTo(tester, find.text('Health'), up: true);
    expect(findAmount('€50.00 → €20.00'), findsOneWidget);
    expect(find.text('Transport'), findsNothing);

    // Gifts' breakdown says why its line is left out (R22, R23).
    await tester.tap(find.text('Gifts'));
    await settle(tester);
    expect(
      find.text(
        'Gifts are one-off spending: their lines are left out of the '
        'calculation.',
      ),
      findsOneWidget,
    );
    expect(tester.widget<CheckboxListTile>(sheetLine).value, isFalse);
    await closeSheet(tester);

    // Health's breakdown: the refunds, with a minus and "Refund" (R29).
    await tester.tap(find.text('Health'));
    await settle(tester);
    expect(findAmount('-€17.50'), findsOneWidget);
    expect(findAmount('-€12.00'), findsOneWidget);
    expect(findAmount('Nov 24 · Refund'), findsOneWidget);
    await closeSheet(tester);

    // Subscriptions: Amazon Prime looks yearly, left out (R33).
    await scrollTo(tester, find.text('Subscriptions'), up: true);
    await tester.tap(find.text('Subscriptions'));
    await settle(tester);
    expect(findAmount('Nov 18 · Looks yearly'), findsOneWidget);
    await closeSheet(tester);

    // Sam leaves the tax balance out: Taxes is created at 0 (R25).
    await scrollTo(tester, find.text('Taxes'));
    await tester.tap(find.text('Taxes'));
    await settle(tester);
    await tester.tap(sheetLine);
    await settle(tester);
    await closeSheet(tester);
    expect(findAmount('Create a Taxes envelope\n€0.00'), findsOneWidget);

    // The recurring payments (R9, R32).
    await scrollTo(tester, find.text('Amazon Prime Fr'));
    expect(findAmount('€42.60 on the 3rd of each month'), findsOneWidget);
    // Each with its envelope (spec 0017, R10).
    expect(
      findAmount(
        '€482.30 every year on Oct 2\nLooks yearly\nIn Insurance',
        exact: true,
      ),
      findsOneWidget,
    );
    expect(
      findAmount(
        '€69.90 every year on Nov 18\nLooks yearly\nIn Subscriptions',
        exact: true,
      ),
      findsOneWidget,
    );
    expect(
      findAmount(
        '€312.00 on the 15th of each month\nSeen once in the files\n'
        'In Taxes',
        exact: true,
      ),
      findsOneWidget,
    );
    expect(find.text('Looks like a subscription'), findsNothing);
    // Both yearly ones ticked by Sam, with their checkboxes: the rest of
    // the row opens the payee's sheet.
    await tapVisible(tester, recurringCheckbox('Amazon Prime Fr'));
    await tapVisible(tester, recurringCheckbox('Maif Contrat Auto'));

    // The Ignored group: one row per payee, not counted (R4).
    await scrollTo(tester, find.text('Ignored (2)'));
    await tester.tap(find.text('Ignored (2)'));
    await settle(tester);
    await scrollTo(tester, find.text('Le Comptoir'));
    expect(
      findAmount('1 line · €23.00 · Not counted in any envelope'),
      findsOneWidget,
    );

    // Apply: the TotalEnergies guess looks right; nothing is left to check.
    await tester.tap(find.text('Apply'));
    await settle(tester);
    expect(find.text('1 guess not checked'), findsOneWidget);
    await tester.tap(find.text('They look right'));
    await settle(tester);
    expect(find.textContaining('without an envelope'), findsNothing);

    final s = await snapshotOf(tester, app);
    final icons = {for (final e in s.data.envelopes) e.name: e.icon};
    expect(icons, containsPair('Car', 'car'));
    expect(icons, containsPair('Clothing', 'clothes'));
    expect(icons, containsPair('Insurance', 'insurance'));
    expect(icons, containsPair('Taxes', 'taxes'));
    expect(icons, containsPair('Gifts', 'gifts'));
    expect(allocated(s, 'Car'), eur(90));
    expect(allocated(s, 'Taxes'), eur(0));
    expect(allocated(s, 'Gifts'), eur(0));
    expect(allocated(s, 'Insurance'), eur(50));
    expect(allocated(s, 'Transport'), eur(60));
    expect(allocated(s, 'Misc'), eur(0));

    RecurringRule rule(String name) =>
        s.data.recurringRules.singleWhere((r) => r.name == name);
    // Insurance is not a subscription; Amazon Prime is, yearly (R8, R32).
    expect(rule('Allianz Iard').isSubscription, isFalse);
    expect(rule('Allianz Iard').frequency, RecurrenceFrequency.monthly);
    expect(rule('Maif Contrat Auto').isSubscription, isFalse);
    expect(rule('Maif Contrat Auto').frequency, RecurrenceFrequency.yearly);
    expect(rule('Maif Contrat Auto').monthOfYear, 10);
    expect(rule('Maif Contrat Auto').dayOfMonth, 2);
    expect(rule('Maif Contrat Auto').startDate, d('2027-10-02'));
    expect(rule('Amazon Prime Fr').isSubscription, isTrue);
    expect(rule('Amazon Prime Fr').frequency, RecurrenceFrequency.yearly);
    expect(rule('Amazon Prime Fr').monthOfYear, 11);
    expect(rule('Amazon Prime Fr').startDate, d('2027-11-18'));
    // AC7: the existing Netflix keeps its flag.
    expect(rule('Netflix').isSubscription, isFalse);
    expect(
      s.data.recurringRules.map((r) => r.name),
      isNot(contains('Direction Generale De Solde Impot')),
    );
  });

  testWidgets('AC4: "Ignore them" before applying ignores the lines to '
      'check, then applies (R5)', (tester) async {
    final app = await openBankExport(tester);
    await paste(tester, november);
    await tester.tap(find.text('Apply'));
    await settle(tester);
    await tester.tap(find.text('They look right'));
    await settle(tester);
    expect(find.text('1 line without an envelope'), findsOneWidget);
    expect(find.text('Place them'), findsOneWidget);
    expect(find.text('Put them in Divers'), findsOneWidget);
    await tester.tap(find.text('Ignore them'));
    await settle(tester);

    // Applied: Loyer and Courses, not Divers (R6).
    expect(find.text('2 allocations changed'), findsOneWidget);
    final s = await snapshotOf(tester, app);
    expect(allocated(s, 'Divers'), eur(0));
    expect(s.payeeRules, hasLength(1)); // E.Leclerc, confirmed.
  });

  testWidgets('AC2: choosing an envelope for an ignored payee counts it '
      'again (R4)', (tester) async {
    await openBankExport(tester);
    await paste(tester, november);
    await tester.tap(find.text('Ignore the rest'));
    await settle(tester);
    ScaffoldMessenger.of(tester.element(find.text('Apply')))
        .removeCurrentSnackBar();
    await settle(tester);
    await scrollTo(tester, find.text('Ignored (2)'));
    await tester.tap(find.text('Ignored (2)'));
    await settle(tester);
    await scrollTo(tester, find.text('La Table De Zoe Paris'));
    await tapVisible(tester, find.text('La Table De Zoe Paris'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Abonnements TV'));
    await settle(tester);
    await closeSheet(tester);
    await scrollTo(tester, find.text('Abonnements TV'), up: true);
    expect(findAmount('€100.00 → €40.00'), findsOneWidget);
  });

  testWidgets('AC24: the review, its buttons and the dialog at 200 % text '
      'size', (tester) async {
    await openBankExport(tester);
    await paste(tester, november);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await settle(tester);
    await scrollTo(tester, find.text('Ignore the rest'));
    expect(tester.takeException(), isNull);
    await scrollTo(tester, find.text('Apply'));
    await tester.tap(find.text('Apply'));
    await settle(tester);
    await tester.tap(find.text('They look right'));
    await settle(tester);
    expect(find.text('Ignore them'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
