import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// Two months in a Crédit Mutuel-like CSV: invented payees and amounts.
/// The envelopes are sized from November (spec 0010, R1).
const twoMonths =
    'Date;Libellé;Débit;Crédit\n'
    '01/10/2026;PRLV SEPA FONCIA LOYER;-780,00;\n'
    '03/10/2026;CARREFOUR MARKET PARIS;-87,35;\n'
    '05/10/2026;PRLV SEPA NETFLIX.COM;-13,49;\n'
    '26/10/2026;VIR ACME SAS SALAIRE;;2410,00\n'
    '01/11/2026;PRLV SEPA FONCIA LOYER;-780,00;\n'
    '04/11/2026;CARREFOUR MARKET PARIS;-64,10;\n'
    '05/11/2026;PRLV SEPA NETFLIX.COM;-13,49;\n'
    '17/11/2026;LA TABLE DE ZOE PARIS;-38,00;\n'
    '19/11/2026;E.LECLERC PARIS;-112,80;\n'
    '22/11/2026;RETRAIT DAB PARIS;-60,00;\n'
    '26/11/2026;VIR ACME SAS SALAIRE;;2410,00\n'
    '28/11/2026;BOULANGERIE DU MARCHE;-9,80;\n';

Future<void> next(WidgetTester tester, [String label = 'Next']) async {
  await tester.tap(find.widgetWithText(FilledButton, label));
  await settle(tester);
}

Money allocated(BudgetSnapshot s, String name) => BudgetEngine.summarize(
  s.data,
  s.periodOf(testToday),
  today: testToday,
).envelopes.firstWhere((e) => e.envelope.name == name).allocated;

void main() {
  spec0016();

  testWidgets('the quick start from a bank export fills the four steps '
      '(spec 0009, AC1, AC16, R34 to R37)', (tester) async {
    setLargeScreen(tester);
    final app = await pumpApp(tester, locale: 'en');

    await tester.tap(find.text('Start from a bank export'));
    await settle(tester);
    await tester.tap(find.text('Paste the content'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), twoMonths);
    await tester.tap(find.text('Read'));
    await settle(tester);

    String text(Finder field) =>
        tester.widget<TextField>(field.first).controller!.text;

    // Step 1: the salary found, and its total in the income field (R34).
    expect(find.text('STEP 1 OF 4'), findsOneWidget);
    expect(
      findAmount('Acme SAS Salaire · €2,410.00 a month · around the 26th'),
      findsOneWidget,
    );
    expect(text(find.byType(TextField).last), '2410');
    await tester.enterText(find.byType(TextField).first, 'Alex');
    await settle(tester);
    await next(tester);

    // Step 2: the salary's day (R35).
    expect(find.text('Your salary arrives around the 26th'), findsOneWidget);
    await next(tester);

    // Step 3: the lines to look at, then the envelopes with their amounts.
    expect(find.text('E.Leclerc Paris'), findsOneWidget);
    expect(find.text('La Table De Zoe Paris'), findsOneWidget);
    Finder amountOf(String envelope) => find.descendant(
      of: find.ancestor(of: find.text(envelope), matching: find.byType(Row)),
      matching: find.byType(TextField),
    );
    expect(text(amountOf('Rent')), '780');
    await tester.scrollUntilVisible(
      find.text('Withdrawals'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(text(amountOf('Withdrawals')), '60');
    expect(text(amountOf('Transport')), isEmpty); // No line: at 0.

    await next(tester);
    expect(find.text('1 guess not checked'), findsOneWidget);
    await tester.tap(find.text('They look right'));
    await settle(tester);
    expect(find.text('2 lines without an envelope'), findsOneWidget);
    await tester.tap(find.text('Put them in Misc'));
    await settle(tester);

    // Step 4: the recurring payments (R37).
    expect(find.text('STEP 4 OF 4'), findsOneWidget);
    expect(find.text('Foncia Loyer'), findsOneWidget);
    expect(find.text('Netflix.com'), findsOneWidget);
    await next(tester, 'Start');

    final s = (await tester.runAsync(app.repository.loadSnapshot))!;
    final income = s.data.incomes.single;
    expect(income.label, 'Acme SAS Salaire');
    expect(income.payDay, 26);
    expect(income.payeeKey, isNotNull);
    expect(allocated(s, 'Rent'), eur(780));
    expect(allocated(s, 'Groceries'), eur(180));
    expect(allocated(s, 'Withdrawals'), eur(60));
    expect(allocated(s, 'Misc'), eur(50));
    // No switch: Transport, with no line, is created at 0 (spec 0017, R4).
    expect(allocated(s, 'Transport'), eur(0));
    expect(
      s.data.recurringRules.map((r) => r.name),
      unorderedEquals(['Foncia Loyer', 'Netflix.com']),
    );
    // Netflix, in Subscriptions, is created as a subscription; the rent is
    // not one (spec 0011, R10).
    bool isSubscription(String name) =>
        s.data.recurringRules.singleWhere((r) => r.name == name).isSubscription;
    expect(isSubscription('Netflix.com'), isTrue);
    expect(isSubscription('Foncia Loyer'), isFalse);
    final groceries = s.data.envelopes.firstWhere((e) => e.name == 'Groceries');
    expect(
      s.payeeRules.map((r) => (r.payeeKey, r.envelopeId)),
      contains(('E LECLERC PARIS', groceries.id)),
    );
    // No transaction comes from the bank lines (AC17).
    expect(
      s.data.transactions.where((t) => t.recurringRuleId == null),
      isEmpty,
    );
  });

  testWidgets('step 3 lists a new envelope only when lines go to it '
      '(spec 0010, R11, AC9)', (tester) async {
    const november =
        'Date;Libellé;Débit;Crédit\n'
        '02/11/2026;F COTIS EUROCOMPTE;-9,50;\n'
        '04/11/2026;CARREFOUR MARKET PARIS;-64,10;\n'
        '15/11/2026;PRLV SEPA DGFIP IMPOT;-210,00;\n'
        '22/11/2026;RETRAIT DAB PARIS;-60,00;\n'
        '26/11/2026;VIR ACME SAS SALAIRE;;2410,00\n'
        '28/11/2026;CARREFOUR MARKET PARIS;-20,00;\n';
    setLargeScreen(tester);
    final app = await pumpApp(tester, locale: 'en');
    await tester.tap(find.text('Start from a bank export'));
    await settle(tester);
    await tester.tap(find.text('Paste the content'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), november);
    await tester.tap(find.text('Read'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'Alex');
    await settle(tester);
    await next(tester);
    await next(tester);

    String text(Finder field) =>
        tester.widget<TextField>(field.first).controller!.text;
    Finder amountOf(String envelope) => find.descendant(
      of: find.ancestor(of: find.text(envelope), matching: find.byType(Row)),
      matching: find.byType(TextField),
    );
    await tester.scrollUntilVisible(
      find.text('Withdrawals'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(text(amountOf('Taxes')), '210');
    expect(text(amountOf('Bank fees')), '10');
    // Insurance is a template since spec 0016 (R36): listed, at 0 with no
    // line, and created (spec 0017, R4). Loans and credits, used by no
    // line, is not listed (R6).
    expect(find.text('Loans and credits'), findsNothing);
    double top(String name) => tester.getTopLeft(find.text(name)).dy;
    expect(top('Taxes'), lessThan(top('Bank fees')));
    expect(top('Bank fees'), lessThan(top('Withdrawals')));

    await next(tester);
    expect(find.text('STEP 4 OF 4'), findsOneWidget);
    await next(tester, 'Start');

    final s = (await tester.runAsync(app.repository.loadSnapshot))!;
    final icons = {for (final e in s.data.envelopes) e.name: e.icon};
    expect(icons['Taxes'], 'taxes');
    expect(icons['Bank fees'], 'bankFees');
    expect(icons['Insurance'], 'insurance');
    expect(allocated(s, 'Insurance'), eur(0));
    expect(icons.containsKey('Loans and credits'), isFalse);
    expect(allocated(s, 'Taxes'), eur(210));
    expect(allocated(s, 'Bank fees'), eur(10));
  });

  testWidgets('typing the income replaces the salaries found (R34)', (
    tester,
  ) async {
    setLargeScreen(tester);
    final app = await pumpApp(tester, locale: 'en');
    await tester.tap(find.text('Start from a bank export'));
    await settle(tester);
    await tester.tap(find.text('Paste the content'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), twoMonths);
    await tester.tap(find.text('Read'));
    await settle(tester);

    await tester.enterText(find.byType(TextField).first, 'Alex');
    await tester.enterText(find.byType(TextField).last, '2500');
    await settle(tester);
    expect(findAmount('a month · around the 26th'), findsNothing);
    await next(tester);
    await next(tester);
    await next(tester);
    await tester.tap(find.text('They look right'));
    await settle(tester);
    await tester.tap(find.text('Put them in Misc'));
    await settle(tester);
    await next(tester, 'Start');

    final s = (await tester.runAsync(app.repository.loadSnapshot))!;
    expect(s.data.incomes.single.label, 'Salary');
    expect(s.data.incomeAmounts.single.amount, eur(2500));
  });

  testWidgets('Back from the steps keeps the files; Get started forgets '
      'them (R37)', (tester) async {
    setLargeScreen(tester);
    await pumpApp(tester, locale: 'en');
    await tester.tap(find.text('Start from a bank export'));
    await settle(tester);
    await tester.tap(find.text('Paste the content'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), twoMonths);
    await tester.tap(find.text('Read'));
    await settle(tester);
    expect(find.text('STEP 1 OF 4'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await tester.tap(find.text('Get started'));
    await settle(tester);
    expect(find.text('STEP 1 OF 3'), findsOneWidget);
    expect(findAmount('around the 26th'), findsNothing);
  });
}

/// November with an insurer, a florist and two small shops to check
/// (spec 0016): invented payees and amounts.
const novemberWithGifts =
    'Date;Libellé;Débit;Crédit\n'
    '02/11/2026;PRLV SEPA FONCIA LOYER;-780,00;\n'
    '03/11/2026;PRLV SEPA ALLIANZ IARD ECH/031126;-42,60;\n'
    '20/11/2026;INTERFLORA 19/11 CARTE X482;-45,00;\n'
    '26/11/2026;BOULANGERIE MARTIN 26/11 CARTE X482;-6,20;\n'
    '26/11/2026;VIR ACME SAS SALAIRE;;2410,00\n'
    '27/11/2026;LE COMPTOIR 27/11 CARTE X482;-23,00;\n';

void spec0016() {
  testWidgets('spec 0016: step 3 ignores the rest, with Undo, and Next '
      'offers "Ignore them"; Insurance and Gifts get their amounts from the '
      'export (R7, R36, AC4, AC22)', (tester) async {
    setLargeScreen(tester);
    final app = await pumpApp(tester, locale: 'en');
    await tester.tap(find.text('Start from a bank export'));
    await settle(tester);
    await tester.tap(find.text('Paste the content'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), novemberWithGifts);
    await tester.tap(find.text('Read'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'Alex');
    await settle(tester);
    await next(tester);
    await next(tester);

    // The same button and snackbar as the review (R7).
    expect(find.text('TO CHECK'), findsOneWidget);
    await tester.tap(find.text('Ignore the rest'));
    await settle(tester);
    expect(find.text('2 lines not counted'), findsOneWidget);
    expect(find.text('TO CHECK'), findsNothing);
    await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
    await settle(tester);
    expect(find.text('TO CHECK'), findsOneWidget);

    // Insurance and Gifts are templates: Insurance from its line, Gifts at
    // 0; no switch (spec 0017, R4).
    String text(Finder field) =>
        tester.widget<TextField>(field.first).controller!.text;
    Finder row(String name) =>
        find.ancestor(of: find.text(name), matching: find.byType(Material));
    Finder amountOf(String name) =>
        find.descendant(of: row(name).first, matching: find.byType(TextField));
    await tester.scrollUntilVisible(
      find.text('Gifts'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(text(amountOf('Insurance')), '50');
    expect(text(amountOf('Gifts')), isEmpty); // 0, shown as its hint.
    expect(find.byType(Switch), findsNothing);

    // Next: the lines left to check can be ignored (R5, R7).
    await next(tester);
    expect(find.text('2 lines without an envelope'), findsOneWidget);
    await tester.tap(find.text('Ignore them'));
    await settle(tester);
    expect(find.text('STEP 4 OF 4'), findsOneWidget);
    // Allianz seen once: not a subscription (R9).
    expect(find.textContaining('Seen once in the files'), findsWidgets);
    expect(find.textContaining('Looks like a subscription'), findsNothing);
    // Its checkbox ticks it; the rest of the row opens its sheet (spec
    // 0017, R10).
    await tester.tap(
      find.descendant(
        of: find.ancestor(
          of: find.text('Allianz Iard'),
          matching: find.byType(ListTile),
        ),
        matching: find.byType(Checkbox),
      ),
    );
    await settle(tester);
    await next(tester, 'Start');

    final s = (await tester.runAsync(app.repository.loadSnapshot))!;
    expect(allocated(s, 'Insurance'), eur(50));
    expect(allocated(s, 'Gifts'), eur(0));
    expect(allocated(s, 'Misc'), eur(0));
    expect(allocated(s, 'Taxes'), eur(0));
    final allianz = s.data.recurringRules.singleWhere(
      (r) => r.name == 'Allianz Iard',
    );
    expect(allianz.isSubscription, isFalse);
  });
}
