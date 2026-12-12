// Spec 0018, part 3: the kind of a recurring payment, instalment plans in
// the editor, Recurring in three groups, and which instalment a payment is.
// Today is 7 December 2026, in the period from 28 November.
import 'package:envelo/src/features/recurring/recurring_editor.dart';
import 'package:envelo/src/widgets/large_amount_field.dart';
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

RecurringKind _kind(WidgetTester tester) => tester
    .widget<SegmentedButton<RecurringKind>>(
      find.byType(SegmentedButton<RecurringKind>),
    )
    .selected
    .single;

bool _kindEnabled(WidgetTester tester, RecurringKind kind) => tester
    .widget<SegmentedButton<RecurringKind>>(
      find.byType(SegmentedButton<RecurringKind>),
    )
    .segments
    .singleWhere((s) => s.value == kind)
    .enabled;

Finder _pill(String label) => _inEditor(find.widgetWithText(ChoiceChip, label));

Future<void> _typeTotal(WidgetTester tester, String amount) async {
  await tester.enterText(
    find.descendant(
      of: find.byType(LargeAmountField),
      matching: find.byType(TextFormField),
    ),
    amount,
  );
  await tester.pump();
}

Future<void> _save(WidgetTester tester, String label) async {
  await tapVisible(tester, _inEditor(find.text(label)));
}

/// [total] in [count] payments from [first], in Divers, saved as the editor
/// saves it, and posted up to today.
Future<String> _addPlan(
  BudgetRepository repository,
  String name,
  num total,
  int count,
  String first,
) async {
  final snapshot = (await repository.loadSnapshot())!;
  final misc = snapshot.data.envelopes.singleWhere((e) => e.isDefault).id;
  final plan = InstalmentPlan.split(
    total: eur(total),
    count: count,
    firstPayment: d(first),
  );
  return repository.saveRecurringRule(
    RecurringRuleDraft(
      name: name,
      envelopeId: misc,
      kind: RecurringKind.instalments,
      frequency: RecurrenceFrequency.monthly,
      dayOfMonth: plan.dayOfMonth,
      startDate: plan.firstPayment,
      endDate: plan.lastPayment,
      prices: plan.prices,
    ),
  );
}

/// A washing machine, 400 € in 4 from 7 November: 2 payments taken. A sofa
/// whose last payment is today. A bike paid off in August.
Future<void> _plans(BudgetRepository repository) async {
  await _addPlan(repository, 'Lave-linge', 400, 4, '2026-11-07');
  await _addPlan(repository, 'Canapé', 1200, 4, '2026-09-07');
  await _addPlan(repository, 'Vélo', 300, 3, '2026-06-07');
}

void main() {
  group('the kind in the editor (AC1, AC2)', () {
    testWidgets('a new payment is a direct debit; each kind shows its form', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());
      await _openRecurring(tester);
      await tester.tap(find.byTooltip('Nouveau prélèvement'));
      await settle(tester);

      expect(find.text('TYPE'), findsOneWidget);
      expect(_kind(tester), RecurringKind.directDebit);
      expect(
        find.text('Loyer, énergie, crédit, impôt : un montant à date fixe.'),
        findsOneWidget,
      );
      expect(find.text('PRIX'), findsOneWidget);
      expect(find.text('CONTRAT'), findsNothing);
      expect(find.text('TOTAL'), findsNothing);

      await tapVisible(tester, _inEditor(find.text('Abonnement')));
      expect(find.text('CONTRAT'), findsOneWidget);
      expect(find.text('PRIX'), findsOneWidget);
      expect(
        find.textContaining('Ce qui se résilie : forfait, streaming'),
        findsOneWidget,
      );

      await tapVisible(tester, _inEditor(find.text('En plusieurs fois')));
      expect(find.text('TOTAL'), findsOneWidget);
      expect(find.text('NOMBRE D’ÉCHÉANCES'), findsOneWidget);
      expect(find.text('Première échéance'), findsOneWidget);
      // Today at first.
      expect(find.text('7 déc. 2026'), findsOneWidget);
      expect(find.text('PRIX'), findsNothing);
      expect(find.text('CONTRAT'), findsNothing);
      expect(find.text('JOUR DU PRÉLÈVEMENT'), findsNothing);
      expect(find.text('Dernier prélèvement (résiliation)'), findsNothing);
      for (final label in ['2', '3', '4', '10', '12', 'Autre']) {
        expect(_pill(label), findsOneWidget);
        expect(tester.widget<ChoiceChip>(_pill(label)).selected, isFalse);
      }
      expect(
        find.text('Lave-linge, canapé, téléphone…'),
        findsOneWidget,
        reason: 'the name hint',
      );
    });

    testWidgets('R6: to or from instalments only before the first payment', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan(), seed: _plans);
      await _openRecurring(tester);

      // Netflix has been taken: Instalments is disabled, with its line.
      await tapVisible(tester, find.text('Netflix'));
      expect(_kindEnabled(tester, RecurringKind.instalments), isFalse);
      expect(_kindEnabled(tester, RecurringKind.subscription), isTrue);
      const locked =
          'Déjà commencé : pour le passer en plusieurs fois ou l’inverse, '
          'supprimez-le et ajoutez-en un nouveau.';
      expect(find.text(locked), findsOneWidget);
      await tester.tap(_inEditor(find.byTooltip('Fermer')));
      await settle(tester);

      // A plan already started: Direct debit and Subscription are disabled.
      await tapVisible(tester, find.text('Lave-linge'));
      expect(_kind(tester), RecurringKind.instalments);
      expect(_kindEnabled(tester, RecurringKind.directDebit), isFalse);
      expect(_kindEnabled(tester, RecurringKind.subscription), isFalse);
      expect(find.text(locked), findsOneWidget);
    });

    testWidgets('R6: a plan not started yet can become a direct debit, '
        'keeping its name and envelope', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(
        tester,
        plan: samplePlan(),
        seed: (repository) =>
            _addPlan(repository, 'Téléphone', 600, 10, '2027-01-03'),
      );
      await _openRecurring(tester);
      await tapVisible(tester, find.text('Téléphone'));
      expect(_kindEnabled(tester, RecurringKind.directDebit), isTrue);
      expect(find.textContaining('Déjà commencé'), findsNothing);

      await tapVisible(tester, _inEditor(find.text('Prélèvement')));
      expect(find.text('PRIX'), findsOneWidget);
      expect(find.text('Téléphone'), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byType(LargeAmountField),
          matching: find.byType(TextFormField),
        ),
        '60',
      );
      await _save(tester, 'Enregistrer');

      final rule = await _rule(tester, app, 'Téléphone');
      expect(rule.kind, RecurringKind.directDebit);
      expect(rule.endDate, isNull);
      final snapshot = await _snapshot(tester, app);
      expect(snapshot.envelope(rule.envelopeId)!.isDefault, isTrue);
    });
  });

  group('the instalments form (AC4, R11 to R16)', () {
    testWidgets('400.00 € in 4 from today: the summary, then posted', (
      tester,
    ) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      await _openRecurring(tester);
      await tester.tap(find.byTooltip('Nouveau prélèvement'));
      await settle(tester);
      await tapVisible(tester, _inEditor(find.text('En plusieurs fois')));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nom'),
        'Lave-linge',
      );
      await _typeTotal(tester, '400');
      await tapVisible(tester, _pill('4'));
      expect(
        findAmount(
          '4 échéances de 100,00 €, la dernière le 7 mars 2027',
          exact: true,
        ),
        findsOneWidget,
      );
      await tapVisible(tester, _inEditor(find.text('Divers')));
      await _save(tester, 'Créer');

      expect(find.byType(RecurringEditor), findsNothing);
      final rule = await _rule(tester, app, 'Lave-linge');
      expect(rule.kind, RecurringKind.instalments);
      expect(rule.startDate, d('2026-12-07'));
      expect(rule.endDate, d('2027-03-07'));
      expect(rule.dayOfMonth, 7);
      expect(rule.prices.changes, [Effective(d('2026-12-07'), eur(100))]);
      // The first payment, today, is posted when saved (R16).
      final posted = (await _snapshot(
        tester,
        app,
      )).data.transactions.where((t) => t.recurringRuleId == rule.id);
      expect(posted.map((t) => (t.date, t.amount)), [
        (d('2026-12-07'), eur(100)),
      ]);
      expect(find.text('EN PLUSIEURS FOIS'), findsOneWidget);
    });

    testWidgets('100.00 € in 3: the summary with the left-over cents', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());
      await _openRecurring(tester);
      await tester.tap(find.byTooltip('Nouveau prélèvement'));
      await settle(tester);
      await tapVisible(tester, _inEditor(find.text('En plusieurs fois')));
      await _typeTotal(tester, '100');
      await tapVisible(tester, _pill('3'));
      expect(
        findAmount(
          '33,34 €, puis 2 échéances de 33,33 €, la dernière le 7 févr. 2027',
          exact: true,
        ),
        findsOneWidget,
      );
    });

    testWidgets('R12, R13: the number is required, from 2 to 60, and the '
        'total at least 0.01 € a payment', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());
      await _openRecurring(tester);
      await tester.tap(find.byTooltip('Nouveau prélèvement'));
      await settle(tester);
      await tapVisible(tester, _inEditor(find.text('En plusieurs fois')));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nom'),
        'Téléphone',
      );
      await tapVisible(tester, _inEditor(find.text('Divers')));
      await _typeTotal(tester, '0,02');
      await _save(tester, 'Créer');
      expect(find.text('Choisissez le nombre d’échéances'), findsOneWidget);
      expect(find.byType(RecurringEditor), findsOneWidget);

      await tapVisible(tester, _pill('3'));
      await _save(tester, 'Créer');
      expect(
        find.text('Le total est trop faible pour 3 échéances'),
        findsOneWidget,
      );

      // Other: a number field, 2 to 60.
      await _typeTotal(tester, '600');
      await tapVisible(tester, _pill('Autre'));
      final other = _inEditor(
        find.widgetWithText(TextFormField, 'Nombre d’échéances'),
      );
      for (final number in ['1', '61']) {
        await tester.enterText(other, number);
        await _save(tester, 'Créer');
        expect(find.text('De 2 à 60 échéances'), findsOneWidget);
        expect(find.byType(RecurringEditor), findsOneWidget);
      }
      await tester.enterText(other, '60');
      await tester.pump();
      expect(
        findAmount(
          '60 échéances de 10,00 €, la dernière le 7 nov. 2031',
          exact: true,
        ),
        findsOneWidget,
      );
      await _save(tester, 'Créer');
      expect(find.byType(RecurringEditor), findsNothing);
    });
  });

  group('what is shown (AC6, AC7, R7, R10, R17 to R19)', () {
    testWidgets('IN INSTALMENTS: what is left, paid off, and ENDED', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan(), seed: _plans);
      await _openRecurring(tester);

      expect(find.text('EN PLUSIEURS FOIS'), findsOneWidget);
      expect(
        findAmount('200,00 € restant à payer', exact: true),
        findsOneWidget,
      );
      expect(
        findAmount('2 échéances restantes · 200,00 € · Divers', exact: true),
        findsOneWidget,
      );
      expect(find.text('Soldé · Divers'), findsOneWidget);
      expect(find.text('Prélevé · 7 déc.'), findsWidgets);

      await tapVisible(tester, find.text('TERMINÉS'));
      expect(find.text('Vélo'), findsOneWidget);
      expect(
        findAmount('3 échéances · 300,00 € · Divers', exact: true),
        findsOneWidget,
      );
    });

    testWidgets('Transactions: "2/4" and "Last instalment", read aloud, '
        'also once edited', (tester) async {
      setLargeScreen(tester);
      final handle = tester.ensureSemantics();
      final app = await pumpApp(tester, plan: samplePlan(), seed: _plans);
      await tester.tap(navItem('Transactions'));
      await settle(tester);

      expect(find.text('Divers · 2/4'), findsOneWidget);
      expect(find.text('Divers · Dernière échéance'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Divers, Échéance 2 sur 4')),
        findsOneWidget,
      );

      // Its amount and date edited: still the second one.
      final machine = await _rule(tester, app, 'Lave-linge');
      final payment = (await _snapshot(tester, app)).data.transactions
          .singleWhere(
            (t) => t.recurringRuleId == machine.id && t.date == testToday,
          );
      await tester.runAsync(
        () => app.repository.updateTransaction(
          Transaction(
            id: payment.id,
            date: d('2026-12-06'),
            amount: eur(95),
            envelopeId: payment.envelopeId,
            description: payment.description,
            recurringRuleId: machine.id,
          ),
        ),
      );
      await settle(tester);
      expect(find.text('Divers · 2/4'), findsOneWidget);

      // Gone with its plan (R22).
      await tester.runAsync(
        () => app.repository.deleteRecurringRule(machine.id),
      );
      await settle(tester);
      expect(find.text('Divers · 2/4'), findsNothing);
      handle.dispose();
    });

    testWidgets("an envelope's screen: the number and what is left", (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan(), seed: _plans);
      await tester.tap(navItem('Enveloppes'));
      await settle(tester);
      await tapVisible(tester, find.text('Divers').first);

      expect(find.text('Divers · 2/4'), findsOneWidget);
      expect(
        findAmount('2 échéances restantes · 200,00 €', exact: true),
        findsOneWidget,
      );
      expect(find.text('Soldé'), findsOneWidget);
      expect(find.text('Vélo'), findsNothing);
    });
  });

  group('editing a started plan (AC10, R21)', () {
    testWidgets('a new total updates the payment taken; the first payment '
        'cannot change', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(
        tester,
        plan: samplePlan(),
        seed: (repository) =>
            _addPlan(repository, 'Canapé', 1200, 4, '2026-12-07'),
      );
      await _openRecurring(tester);
      await tapVisible(tester, find.text('Canapé'));

      expect(
        find.text(
          '1 échéance déjà passée : un nouveau total ou nombre modifie aussi '
          'les échéances passées, sauf celles que vous avez changées '
          'vous-même. La date de la première reste.',
        ),
        findsOneWidget,
      );
      final first = tester.widget<ListTile>(
        find.widgetWithText(ListTile, 'Première échéance'),
      );
      expect(first.onTap, isNull);
      expect(tester.widget<ChoiceChip>(_pill('4')).selected, isTrue);

      await _typeTotal(tester, '1000');
      await _save(tester, 'Enregistrer');

      final sofa = await _rule(tester, app, 'Canapé');
      expect(sofa.startDate, d('2026-12-07'));
      final posted = (await _snapshot(
        tester,
        app,
      )).data.transactions.where((t) => t.recurringRuleId == sofa.id);
      expect(posted.single.amount, eur(250));
    });

    testWidgets('the number cannot go below the payments taken', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(
        tester,
        plan: samplePlan(),
        seed: (repository) =>
            _addPlan(repository, 'Canapé', 1200, 4, '2026-10-07'),
      );
      await _openRecurring(tester);
      await tapVisible(tester, find.text('Canapé'));

      expect(find.textContaining('3 échéances déjà passées'), findsOneWidget);
      expect(tester.widget<ChoiceChip>(_pill('2')).onSelected, isNull);
      expect(tester.widget<ChoiceChip>(_pill('3')).onSelected, isNotNull);
    });
  });

  testWidgets('AC13: at 200 % text size, the editor and the groups fit', (
    tester,
  ) async {
    setLargeScreen(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, plan: samplePlan(), seed: _plans);
    await _openRecurring(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('EN PLUSIEURS FOIS'), findsOneWidget);

    await tapVisible(tester, find.text('Lave-linge'));
    expect(tester.takeException(), isNull);
    await tapVisible(tester, _pill('Autre'));
    expect(tester.takeException(), isNull);
  });
}
