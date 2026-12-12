import 'dart:convert';
import 'dart:io';

import 'package:envelo/src/features/import/bank_export_screen.dart';
import 'package:envelo/src/features/import/bank_import.dart';
import 'package:envelo/src/features/import/columns_screen.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// November 2026 in a Crédit Mutuel-like CSV: invented payees and amounts.
const november =
    'Date;Libellé;Débit;Crédit\n'
    '02/11/2026;PRLV SEPA FONCIA LOYER;-780,00;\n'
    '03/11/2026;CARREFOUR MARKET PARIS;-87,35;\n'
    '17/11/2026;E.LECLERC PARIS;-112,80;\n'
    '21/11/2026;LA TABLE DE ZOE PARIS;-38,00;\n'
    '26/11/2026;VIR ACME SAS SALAIRE;;2410,00\n'
    '28/11/2026;VIREMENT INTERNE VERS CPT 123;-300,00;\n';

/// Three months, from 2 September to 28 November 2026: invented payees and
/// amounts (spec 0010's example, shortened).
final threeMonths = StringBuffer('Date;Libellé;Débit;Crédit\n')
  ..writeAll([
    for (final month in ['09', '10', '11']) ...[
      '15/$month/2026;PRLV SEPA DGFIP IMPOT;-210,00;\n',
      for (final day in ['06', '12', '19', '25'])
        '$day/$month/2026;CARTE $day/$month BOULANGERIE MARTIN;-6,85;\n',
      '26/$month/2026;VIR ACME SAS SALAIRE;;2410,00\n',
    ],
    '02/09/2026;CARTE 02/09 FNAC;-15,00;\n',
    '08/11/2026;CARTE 08/11 LA TABLE DE ZOE;-38,00;\n',
    '14/11/2026;CARTE 14/11 FNAC;-49,99;\n',
    '22/11/2026;CARTE 22/11 LA TABLE DE ZOE;-38,00;\n',
    '28/11/2026;CARTE 28/11 MONOPRIX;-20,00;\n',
  ]);

Future<TestApp> openBankExport(
  WidgetTester tester, {
  List<BankFile> picked = const [],
  SetupPlan? plan,
}) async {
  setLargeScreen(tester);
  final app = await pumpApp(
    tester,
    plan: plan ?? samplePlan(periodStartDay: 1),
    locale: 'en',
    overrides: [pickBankFilesProvider.overrideWithValue((_) async => picked)],
  );
  await openSettingsFromHome(tester, 'Settings');
  await tester.scrollUntilVisible(
    find.text('Data and backup'),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tapVisible(tester, find.text('Data and backup'));
  await tapVisible(tester, find.text('Import').last);
  expect(find.text('From a bank export'), findsOneWidget);
  expect(
    find.textContaining('CSV or OFX: envelopes, recurring payments'),
    findsOneWidget,
  );
  await tester.tap(find.text('From a bank export'));
  await settle(tester);
  expect(find.textContaining('Download two or three full months'), findsOne);
  return app;
}

Future<void> paste(WidgetTester tester, String text) async {
  await tester.tap(find.text('Paste the content'));
  await settle(tester);
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.text('Read'));
  await settle(tester);
}

Future<BudgetSnapshot> snapshotOf(WidgetTester tester, TestApp app) async =>
    (await tester.runAsync(app.repository.loadSnapshot))!;

Money allocated(BudgetSnapshot s, String name) => BudgetEngine.summarize(
  s.data,
  s.periodOf(testToday),
  today: testToday,
).envelopes.firstWhere((e) => e.envelope.name == name).allocated;

void main() {
  testWidgets('Settings → Import → bank export, applied and undone '
      '(AC1, R31 to R33)', (tester) async {
    final app = await openBankExport(tester);
    await paste(tester, november);

    // The review.
    expect(find.textContaining('6 lines'), findsOneWidget);
    expect(find.textContaining('1 period'), findsOneWidget);
    expect(find.text('GUESSES TO CHECK'), findsOneWidget);
    expect(find.text('E.Leclerc Paris'), findsOneWidget);
    expect(find.text('TO CHECK'), findsOneWidget);
    expect(find.text('La Table De Zoe Paris'), findsOneWidget);
    expect(findAmount('1 line · €38.00'), findsOneWidget);
    // One covered period and nothing outside it: no second summary line
    // (spec 0010, R3).
    expect(find.textContaining('Envelopes are worked out'), findsNothing);
    expect(findAmount('€800.00 → €780.00'), findsOneWidget);
    expect(findAmount('€200.00 → €210.00'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ignored (1)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Ignored (1)'), findsOneWidget);
    expect(find.text('Columns'), findsOneWidget);

    // Apply: guesses, then lines without an envelope.
    await tester.tap(find.text('Apply'));
    await settle(tester);
    expect(find.text('1 guess not checked'), findsOneWidget);
    await tester.tap(find.text('They look right'));
    await settle(tester);
    expect(find.text('1 line without an envelope'), findsOneWidget);
    await tester.tap(find.text('Put them in Divers'));
    await settle(tester);

    // The summary: Loyer, Courses, and Divers for the line put there.
    expect(find.text('3 allocations changed'), findsOneWidget);
    expect(find.text('1 income updated'), findsOneWidget);
    var s = await snapshotOf(tester, app);
    expect(allocated(s, 'Loyer'), eur(780));
    expect(allocated(s, 'Courses'), eur(210));
    expect(allocated(s, 'Divers'), eur(40));
    expect(s.data.incomes.map((i) => i.label), contains('Acme SAS Salaire'));
    expect(s.payeeRules, hasLength(1)); // E.Leclerc, confirmed.

    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(find.text('Import undone'), findsOneWidget);
    s = await snapshotOf(tester, app);
    expect(allocated(s, 'Loyer'), eur(800));
    expect(allocated(s, 'Courses'), eur(200));
    expect(allocated(s, 'Divers'), eur(0));
    expect(s.data.incomes.map((i) => i.label), ['Salaire']);
    expect(s.payeeRules, isEmpty);
  });

  testWidgets('spec 0010: sized from November, one row per payee, the rest '
      'in Misc, a Taxes envelope created (AC1, AC4 to AC8)', (tester) async {
    final app = await openBankExport(tester);
    await paste(tester, threeMonths.toString());

    // The summary, then the period that sizes the envelopes (R3).
    expect(find.textContaining('3 periods'), findsOneWidget);
    expect(
      find.text(
        'Envelopes are worked out from November; the other lines find '
        'recurring payments and income.',
      ),
      findsOneWidget,
    );

    // To check: November's lines, one row per payee, largest first (R5).
    final rows = ['La Table De Zoe', 'Fnac', 'Boulangerie Martin'];
    for (final row in rows) {
      expect(find.text(row), findsOneWidget);
    }
    final tops = [for (final row in rows) tester.getTopLeft(find.text(row)).dy];
    expect(tops, [...tops]..sort());
    expect(findAmount('2 lines · €76.00'), findsOneWidget);
    expect(findAmount('1 line · €49.99'), findsOneWidget);
    expect(findAmount('4 lines · €27.40'), findsOneWidget);

    // The Taxes envelope, to create (R10).
    await tester.scrollUntilVisible(
      findAmount('Create a Taxes envelope'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(findAmount('Create a Taxes envelope\n€210.00'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('La Table De Zoe'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );

    // The payee's sheet places both lines, and keeps a rule (R6).
    await tester.tap(find.text('La Table De Zoe'));
    await settle(tester);
    expect(find.text('CARTE 22/11 LA TABLE DE ZOE'), findsOneWidget);
    expect(findAmount('-€38.00'), findsNWidgets(2));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Abonnements TV'));
    await settle(tester);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);
    expect(find.text('La Table De Zoe'), findsNothing);

    // The rest in Misc, without rules (R7).
    await tester.tap(find.text('Put the rest in Divers'));
    await settle(tester);
    expect(find.text('TO CHECK'), findsNothing);

    await tester.tap(find.text('Apply'));
    await settle(tester);
    final s = await snapshotOf(tester, app);
    final taxes = s.data.envelopes.singleWhere((e) => e.name == 'Taxes');
    expect(taxes.icon, 'taxes');
    expect(allocated(s, 'Taxes'), eur(210));
    expect(allocated(s, 'Abonnements TV'), eur(80));
    // Fnac 49.99 € + Boulangerie Martin 27.40 € = 77.39 € → 80 €; Monoprix
    // is Groceries.
    expect(allocated(s, 'Divers'), eur(80));
    expect(
      s.data.recurringRules
          .singleWhere((r) => r.payeeKey == 'DGFIP IMPOT')
          .envelopeId,
      taxes.id,
    );
    expect(s.payeeRules.map((r) => r.payeeKey), ['LA TABLE DE ZOE']);
  });

  testWidgets('the review and a payee sheet at 200 % text size '
      '(spec 0010, AC13)', (tester) async {
    await openBankExport(tester);
    await paste(tester, '${threeMonths}17/11/2026;E.LECLERC PARIS;-112,80;\n');
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('GUESSES TO CHECK'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Put the rest in Divers'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Fnac'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Always for Fnac'), findsOneWidget);
  });

  testWidgets('moving a line moves its payee and keeps a rule (R19)', (
    tester,
  ) async {
    final app = await openBankExport(tester);
    await paste(tester, november);

    await tester.tap(find.text('La Table De Zoe Paris'));
    await settle(tester);
    expect(find.text('As written by the bank'), findsOneWidget);
    expect(find.text('LA TABLE DE ZOE PARIS'), findsOneWidget);
    expect(find.text('Always for La Table De Zoe Paris'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Abonnements TV'));
    await settle(tester);
    await tester.tapAt(const Offset(10, 10)); // Closes the sheet.
    await settle(tester);
    expect(find.text('TO CHECK'), findsNothing);

    await tester.tap(find.text('Apply'));
    await settle(tester);
    await tester.tap(find.text('They look right'));
    await settle(tester);
    final s = await snapshotOf(tester, app);
    final tv = s.data.envelopes.firstWhere((e) => e.name == 'Abonnements TV');
    expect(
      s.payeeRules.map((r) => (r.payeeKey, r.envelopeId)),
      contains(('LA TABLE DE ZOE PARIS', tv.id)),
    );
  });

  testWidgets('"Place them" keeps Apply off until every line is placed '
      '(R32)', (tester) async {
    await openBankExport(tester);
    await paste(tester, november);
    await tester.tap(find.text('Apply'));
    await settle(tester);
    await tester.tap(find.text('They look right'));
    await settle(tester);
    await tester.tap(find.text('Place them'));
    await settle(tester);
    final apply = find.widgetWithText(FilledButton, 'Apply');
    expect(tester.widget<FilledButton>(apply).onPressed, isNull);

    await tester.tap(find.text('La Table De Zoe Paris'));
    await settle(tester);
    await tester.tap(find.text('Leave out of the calculation'));
    await settle(tester);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);
    expect(tester.widget<FilledButton>(apply).onPressed, isNotNull);
  });

  testWidgets('leaving the review asks before discarding (R33)', (
    tester,
  ) async {
    final app = await openBankExport(tester);
    await paste(tester, november);
    await tester.pageBack();
    await settle(tester);
    expect(find.text('Discard this import?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await settle(tester);
    expect(find.text('Choose files'), findsOneWidget);
    final s = await snapshotOf(tester, app);
    expect(allocated(s, 'Loyer'), eur(800));
  });

  testWidgets('files that cannot be read say why (R5, AC22)', (tester) async {
    await openBankExport(tester);
    await paste(tester, '!Type:Bank\nD03/11/2026\nT-87.35\n^\n');
    expect(
      find.text(
        'Envelo reads OFX and CSV files. Download the file again in one of '
        'these formats.',
      ),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'hello');
    await tester.tap(find.text('Read'));
    await settle(tester);
    expect(
      find.text(
        'This file could not be read. Download it again from your bank as '
        'OFX or CSV.',
      ),
      findsOneWidget,
    );
    await tester.enterText(
      find.byType(TextField),
      'Date;Libellé;Montant;Devise\n13/11/2026;COFFEE;-4,50;USD\n',
    );
    await tester.tap(find.text('Read'));
    await settle(tester);
    expect(
      find.text('This file is in USD, your budget is in EUR.'),
      findsOneWidget,
    );
  });

  testWidgets('unknown columns are chosen once and remembered (R8, AC5)', (
    tester,
  ) async {
    const unknown =
        'Jour;Texte;Valeur;Frais\n'
        '03/11/2026;CARREFOUR MARKET LYON;-87,35;0,00\n'
        '05/11/2026;PRLV SEPA NETFLIX.COM;-15,99;-1,20\n'
        '26/11/2026;VIR ACME SAS SALAIRE;2410,00;0,00\n';
    await openBankExport(tester);
    await paste(tester, unknown);
    expect(find.byType(ColumnsScreen), findsOneWidget);
    expect(find.text('Jour'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text('Choose a date column'), findsOneWidget);

    Future<void> choose(String column, String role) async {
      final dropdown = find.descendant(
        of: find.ancestor(of: find.text(column), matching: find.byType(Card)),
        matching: find.byType(DropdownButton<ColumnRole>),
      );
      await tester.tap(dropdown);
      await settle(tester);
      await tester.tap(find.text(role).last);
      await settle(tester);
    }

    await choose('Jour', 'Date');
    await choose('Texte', 'Label');
    await choose('Valeur', 'Amount');
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.textContaining('3 lines'), findsOneWidget);

    // Back, and the same layout again: no Columns screen this time.
    await tester.pageBack();
    await settle(tester);
    await tester.tap(find.text('Discard'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), unknown);
    await tester.tap(find.text('Read'));
    await settle(tester);
    expect(find.byType(ColumnsScreen), findsNothing);
    expect(find.textContaining('3 lines'), findsOneWidget);
  });

  testWidgets('files chosen with the picker are read together (R3)', (
    tester,
  ) async {
    List<int> fixture(String name) =>
        File('../packages/envelo_import/test/fixtures/$name').readAsBytesSync();
    await openBankExport(
      tester,
      picked: [
        BankFile.bytes('a.csv', fixture('creditmutuel.csv')),
        BankFile.bytes('b.ofx', fixture('creditmutuel-money2003.ofx')),
      ],
    );
    await tester.tap(find.text('Choose files'));
    await settle(tester);
    // The CSV and the OFX of one account: each line counted once.
    expect(find.textContaining('36 lines'), findsOneWidget);
    expect(find.textContaining('3 periods'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('RECURRING PAYMENTS'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('RECURRING PAYMENTS'), findsOneWidget);
    expect(
      utf8.decode(fixture('creditmutuel-money2003.ofx').take(9).toList()),
      'OFXHEADER',
    );
  });
}
