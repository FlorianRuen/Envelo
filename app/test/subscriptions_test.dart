// Spec 0011, part 2: subscriptions in Recurring and the recurring editor,
// as spec 0018 changed them: the Subscription kind, the SUBSCRIPTIONS group.
import 'package:envelo/src/features/recurring/recurring_editor.dart';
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

Finder _switch(String title) => find.widgetWithText(SwitchListTile, title);

RecurringKind _kind(WidgetTester tester) => tester
    .widget<SegmentedButton<RecurringKind>>(
      find.byType(SegmentedButton<RecurringKind>),
    )
    .selected
    .single;

Future<void> _chooseKind(WidgetTester tester, String label) =>
    tapVisible(tester, _inEditor(find.text(label)));

bool _isOn(WidgetTester tester, String title) =>
    tester.widget<SwitchListTile>(_switch(title)).value;

Future<void> _save(WidgetTester tester) async {
  await tester.tap(_inEditor(find.text('Enregistrer')));
  await settle(tester);
}

/// Saves a subscription in the envelope [envelope] of the sample plan.
Future<void> _addSubscription(
  WidgetTester tester,
  TestApp app, {
  required String name,
  required num price,
  int day = 12,
  int? month,
  String envelope = 'Abonnements TV',
  String start = '2026-01-01',
  String? end,
  String? commitment,
  int? renewal,
  bool isSubscription = true,
}) async {
  final snapshot = await _snapshot(tester, app);
  final envelopeId = snapshot.data.envelopes
      .singleWhere((e) => e.name == envelope)
      .id;
  await tester.runAsync(
    () => app.repository.saveRecurringRule(
      RecurringRuleDraft(
        name: name,
        envelopeId: envelopeId,
        frequency: month == null
            ? RecurrenceFrequency.monthly
            : RecurrenceFrequency.yearly,
        dayOfMonth: day,
        monthOfYear: month,
        startDate: d(start),
        endDate: end == null ? null : d(end),
        prices: [Effective(d(start), eur(price))],
        kind: isSubscription
            ? RecurringKind.subscription
            : RecurringKind.directDebit,
        commitmentEnd: commitment == null ? null : d(commitment),
        renewalMonths: renewal,
      ),
    ),
  );
  await settle(tester);
}

/// The spec's totals example, on 7 December 2026: phone 19.99 € a month,
/// committed until 12 June 2027; a music service 13.49 € a month, committed
/// until 15 January 2027 (soon); car insurance 480 € a year, renewed every
/// 12 months on 1 March; and a gym that ended in September.
Future<void> _addExample(WidgetTester tester, TestApp app) async {
  await _addSubscription(
    tester,
    app,
    name: 'Forfait mobile',
    price: 19.99,
    commitment: '2027-06-12',
  );
  await _addSubscription(
    tester,
    app,
    name: 'Musique',
    price: 13.49,
    day: 5,
    commitment: '2027-01-15',
  );
  await _addSubscription(
    tester,
    app,
    name: 'Assurance auto',
    price: 480,
    day: 1,
    month: 3,
    envelope: 'Loyer',
    commitment: '2026-03-01',
    renewal: 12,
  );
  await _addSubscription(
    tester,
    app,
    name: 'Salle de sport',
    price: 35,
    day: 3,
    end: '2026-09-03',
    commitment: '2026-09-03',
  );
}

void main() {
  group('Recurring payment editor (AC1, AC2)', () {
    testWidgets('the Subscription kind shows the contract, each control '
        'when it applies', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      await _openRecurring(tester);
      await tester.tap(find.text('Netflix'));
      await settle(tester);

      expect(_kind(tester), RecurringKind.directDebit);
      expect(find.text('CONTRAT'), findsNothing);
      expect(find.text('Engagé jusqu’au'), findsNothing);

      await _chooseKind(tester, 'Abonnement');
      expect(find.text('CONTRAT'), findsOneWidget);
      expect(find.text('Engagé jusqu’au'), findsOneWidget);
      // No commitment date yet: neither renewal nor stop.
      expect(_switch('Se renouvelle automatiquement'), findsNothing);
      expect(_switch('Arrêter les prélèvements à la fin'), findsNothing);

      // The date picker opens 12 months after the next payment, 5 December.
      await tapVisible(tester, find.text('Engagé jusqu’au'));
      await tester.tap(find.text('OK'));
      await settle(tester);
      expect(find.text('5 déc. 2027'), findsOneWidget);
      expect(_switch('Se renouvelle automatiquement'), findsOneWidget);
      expect(_switch('Arrêter les prélèvements à la fin'), findsOneWidget);

      // Stop at the end: the last payment is the commitment date; off
      // clears it.
      await tapVisible(tester, _switch('Arrêter les prélèvements à la fin'));
      expect(find.text('5 déc. 2027'), findsNWidgets(2));
      await tapVisible(tester, _switch('Arrêter les prélèvements à la fin'));
      expect(find.text('5 déc. 2027'), findsOneWidget);

      // Renews: the terms, 12 months chosen; no stop.
      await tapVisible(tester, _switch('Se renouvelle automatiquement'));
      expect(_switch('Arrêter les prélèvements à la fin'), findsNothing);
      for (final term in ['1 mois', '3 mois', '6 mois', '12 mois']) {
        expect(find.widgetWithText(ChoiceChip, term), findsOneWidget);
      }
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '12 mois'))
            .selected,
        isTrue,
      );
      await tapVisible(tester, find.widgetWithText(ChoiceChip, '6 mois'));
      await _save(tester);

      final rule = await _rule(tester, app, 'Netflix');
      expect(rule.isSubscription, isTrue);
      expect(rule.commitmentEnd, d('2027-12-05'));
      expect(rule.renewalMonths, 6);
      expect(rule.endDate, isNull);
    });

    testWidgets('stop at the end sets the last payment; a new commitment '
        'date moves it', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      await _addSubscription(
        tester,
        app,
        name: 'Salle de sport',
        price: 35,
        day: 3,
        commitment: '2027-09-03',
      );
      await _openRecurring(tester);
      await tapVisible(tester, find.text('Salle de sport'));

      expect(_kind(tester), RecurringKind.subscription);
      expect(find.text('3 sept. 2027'), findsOneWidget);
      expect(_isOn(tester, 'Se renouvelle automatiquement'), isFalse);
      await tapVisible(tester, _switch('Arrêter les prélèvements à la fin'));
      expect(find.text('3 sept. 2027'), findsNWidgets(2));
      await _save(tester);

      var rule = await _rule(tester, app, 'Salle de sport');
      expect(rule.commitmentEnd, d('2027-09-03'));
      expect(rule.endDate, d('2027-09-03'));
      expect(rule.renewalMonths, isNull);

      // Opened again, the switch is on; removing the commitment date turns
      // it off and clears the last payment.
      await tapVisible(tester, find.text('Salle de sport'));
      expect(_isOn(tester, 'Arrêter les prélèvements à la fin'), isTrue);
      await tapVisible(
        tester,
        find.descendant(
          of: find.widgetWithText(ListTile, 'Engagé jusqu’au'),
          matching: find.byTooltip('Retirer'),
        ),
      );
      expect(_switch('Arrêter les prélèvements à la fin'), findsNothing);
      await _save(tester);
      rule = await _rule(tester, app, 'Salle de sport');
      expect(rule.isSubscription, isTrue);
      expect(rule.commitmentEnd, isNull);
      expect(rule.endDate, isNull);
    });

    testWidgets('spec 0018, R6: a direct debit again, the contract is '
        'cleared when saving', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      await _addSubscription(
        tester,
        app,
        name: 'Assurance auto',
        price: 480,
        day: 1,
        month: 3,
        commitment: '2026-03-01',
        renewal: 12,
      );
      await _openRecurring(tester);
      await tapVisible(tester, find.text('Assurance auto'));
      expect(_isOn(tester, 'Se renouvelle automatiquement'), isTrue);

      await _chooseKind(tester, 'Prélèvement');
      expect(find.text('CONTRAT'), findsNothing);
      await _save(tester);

      final rule = await _rule(tester, app, 'Assurance auto');
      expect(rule.isSubscription, isFalse);
      expect(rule.commitmentEnd, isNull);
      expect(rule.renewalMonths, isNull);
    });
  });

  group('SUBSCRIPTIONS (spec 0018, R7, R8)', () {
    testWidgets('the summary and the order of spec 0011, R6', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      await _addExample(tester, app);
      await _openRecurring(tester);

      // No All · Subscriptions capsule any more.
      expect(find.byType(SegmentedButton<bool>), findsNothing);
      expect(
        findAmount('73,48 € par mois · 881,76 € par an', exact: true),
        findsOneWidget,
      );

      // Netflix is a direct debit, above.
      double y(String name) => tester.getTopLeft(find.text(name)).dy;
      final group = y('ABONNEMENTS');
      expect(y('PRÉLÈVEMENTS') < y('Netflix') && y('Netflix') < group, isTrue);

      // In order: ends soon, committed, the others; then ended.
      final ended = y('TERMINÉS');
      expect(group < y('Musique'), isTrue);
      expect(y('Musique') < y('Forfait mobile'), isTrue);
      expect(y('Forfait mobile') < y('Assurance auto'), isTrue);
      expect(y('Assurance auto') < ended, isTrue);
      expect(find.text('BIENTÔT RENOUVELÉS'), findsNothing);
      expect(find.text('ENGAGÉS'), findsNothing);

      expect(
        find.text('Engagé jusqu’au 15 janv. 2027 · Abonnements TV'),
        findsOneWidget,
      );
      expect(
        find.text('Engagé jusqu’au 12 juin 2027 · Abonnements TV'),
        findsOneWidget,
      );
      expect(find.text('Renouvelé le 1 mars · Loyer'), findsOneWidget);
      expect(findAmount('19,99 € / mois', exact: true), findsOneWidget);
      expect(findAmount('480,00 € / an', exact: true), findsOneWidget);

      // ENDED is folded.
      expect(find.text('Salle de sport'), findsNothing);
      await tapVisible(tester, find.text('TERMINÉS'));
      expect(find.text('Salle de sport'), findsOneWidget);

      // A row opens its editor.
      await tapVisible(tester, find.text('Forfait mobile'));
      expect(find.byType(RecurringEditor), findsOneWidget);
    });

    testWidgets('no commitment: by price, highest first', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      await _addSubscription(tester, app, name: 'Musique', price: 13.49);
      await _addSubscription(tester, app, name: 'Box', price: 29.99);
      await _addSubscription(
        tester,
        app,
        name: 'Antivirus',
        price: 60,
        day: 1,
        month: 3,
      );
      await _openRecurring(tester);

      double y(String name) => tester.getTopLeft(find.text(name)).dy;
      // 29.99 € a month, 13.49 € a month, then 60 € a year (5 € a month).
      expect(y('Box') < y('Musique'), isTrue);
      expect(y('Musique') < y('Antivirus'), isTrue);
      expect(find.text('Sans engagement · Abonnements TV'), findsNWidgets(3));
    });

    testWidgets('R8: with no subscription, the group is hidden', (
      tester,
    ) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: samplePlan());
      await _openRecurring(tester);

      expect(find.text('ABONNEMENTS'), findsNothing);
      expect(find.text('Netflix'), findsOneWidget);
    });

    testWidgets('R7: the tag when it ends or renews within 60 days', (
      tester,
    ) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan());
      await _addExample(tester, app);
      await _addSubscription(
        tester,
        app,
        name: 'Box',
        price: 29.99,
        commitment: '2026-12-20',
        renewal: 12,
      );
      await _openRecurring(tester);

      // The music service's commitment ends on 15 January, the box renews
      // on 20 December.
      Finder tagged(String name, String tag) => find.descendant(
        of: find.ancestor(of: find.text(tag), matching: find.byType(Wrap)),
        matching: find.text(name),
      );
      expect(find.text('Fin d’engagement proche'), findsOneWidget);
      expect(tagged('Musique', 'Fin d’engagement proche'), findsOneWidget);
      expect(find.text('Renouvelé bientôt'), findsOneWidget);
      expect(tagged('Box', 'Renouvelé bientôt'), findsOneWidget);
      double y(String name) => tester.getTopLeft(find.text(name)).dy;
      expect(y('Box') < y('Musique'), isTrue);
    });

    testWidgets('in English', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan(), locale: 'en');
      await _addExample(tester, app);
      await tester.tap(navItem('Recurring'));
      await settle(tester);

      expect(find.text('DIRECT DEBITS'), findsOneWidget);
      expect(find.text('SUBSCRIPTIONS'), findsOneWidget);
      expect(
        findAmount('€73.48 per month · €881.76 per year', exact: true),
        findsOneWidget,
      );
      expect(find.text('Ends soon'), findsOneWidget);
      expect(find.text('Renews on Mar 1 · Loyer'), findsOneWidget);
      expect(findAmount('€19.99 / month', exact: true), findsOneWidget);
      expect(findAmount('€480.00 / year', exact: true), findsOneWidget);
    });
  });

  testWidgets('at 200 % text size, the view and the editor fit', (
    tester,
  ) async {
    setLargeScreen(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final app = await pumpApp(tester, plan: samplePlan());
    await _addExample(tester, app);
    await _openRecurring(tester);
    expect(tester.takeException(), isNull);

    await tapVisible(tester, find.text('Assurance auto'));
    await tapVisible(tester, find.text('Engagé jusqu’au'));
    await tester.tap(find.text('OK'));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });
}
