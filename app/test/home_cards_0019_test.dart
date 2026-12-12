// Spec 0019: Home's card and income row, the envelope cards, the rows of
// Envelopes and an envelope's screen, with the demo budget's December
// (spec 0001), seen on 7 December: 25 days left.
import 'package:envelo/src/widgets/envelope_card.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// Alex's budget: 2 400 € a month, periods from [periodStartDay]. Rent
/// 850 € (taken on the 1st), Groceries 320 €, Outings 150 €, Subscriptions
/// 45 € (video 13.49 € on the 5th, music 10.99 € on the 20th, phone plan
/// 15.99 € on the 25th), Misc 80 €.
SetupPlan alexPlan({int periodStartDay = 1, num rent = 850}) => SetupPlan(
  currency: Currency.eur,
  periodStartDay: periodStartDay,
  defaultEnvelopeName: 'Misc',
  defaultAllocation: eur(80),
  members: [
    MemberDraft(
      name: 'Alex',
      incomes: [IncomeDraft(label: 'Salary', amount: eur(2400), payDay: 1)],
    ),
  ],
  envelopes: [
    EnvelopeDraft(name: 'Rent', allocation: eur(rent), icon: 'home'),
    EnvelopeDraft(name: 'Groceries', allocation: eur(320), icon: 'groceries'),
    EnvelopeDraft(name: 'Outings', allocation: eur(150), icon: 'outings'),
    EnvelopeDraft(
      name: 'Subscriptions',
      allocation: eur(45),
      icon: 'subscriptions',
    ),
  ],
  recurringRules: [
    for (final (name, envelope, day, amount) in [
      ('Rent', 'Rent', 1, 850),
      ('Video streaming', 'Subscriptions', 5, 13.49),
      ('Music', 'Subscriptions', 20, 10.99),
      ('Phone plan', 'Subscriptions', 25, 15.99),
    ])
      RecurringRuleDraft(
        name: name,
        envelopeName: envelope,
        frequency: RecurrenceFrequency.monthly,
        dayOfMonth: day,
        prices: [Effective(d('2026-01-01'), eur(amount))],
      ),
  ],
);

/// Spending by hand: Groceries 278.40 €, Outings 172.50 €, Misc 18.90 €.
Future<void> spend(BudgetRepository repository) async {
  final snapshot = (await repository.loadSnapshot())!;
  final ids = {for (final e in snapshot.data.envelopes) e.name: e.id};
  for (final (day, envelope, amount) in [
    ('2026-12-03', 'Groceries', 278.40),
    ('2026-12-04', 'Outings', 172.50),
    ('2026-12-06', 'Misc', 18.90),
  ]) {
    await repository.addTransaction(
      date: d(day),
      amount: eur(amount),
      envelopeId: ids[envelope]!,
    );
  }
}

Future<TestApp> pumpAlex(
  WidgetTester tester, {
  int periodStartDay = 1,
  num rent = 850,
}) {
  setLargeScreen(tester);
  return pumpApp(
    tester,
    plan: alexPlan(periodStartDay: periodStartDay, rent: rent),
    seed: spend,
    locale: 'en',
  );
}

/// The envelope card of [name] on Home.
Finder card(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(EnvelopeCard));

Finder inCard(String name, Finder finder) =>
    find.descendant(of: card(name), matching: finder);

Future<void> openEnvelope(WidgetTester tester, String name) async {
  await tester.scrollUntilVisible(card(name), 200);
  await tapVisible(tester, card(name));
}

void main() {
  group("Home's card (R1 to R3; AC4)", () {
    testWidgets('available, spent and to come, in envelopes, the income', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpAlex(tester);

      expect(findAmount('€84.73', exact: true), findsOneWidget);
      expect(find.text('25 days left'), findsOneWidget);
      expect(
        findAmount('€1,333.29 spent · €26.98 to come', exact: true),
        findsOneWidget,
      );
      expect(
        findAmount('of €1,445.00 in envelopes', exact: true),
        findsOneWidget,
      );
      expect(
        findAmount('Income €2,400.00 · €955.00 to allocate', exact: true),
        findsOneWidget,
      );
      // No PER DAY, no TO ALLOCATE tile.
      expect(find.text('PER DAY'), findsNothing);
      expect(find.text('TO ALLOCATE'), findsNothing);
      // The bar: 84.73 € of 1 445.00 € left, 5 %; amber, the totals near
      // the limit (469.80 € by hand of 554.53 € free).
      expect(find.bySemanticsLabel(RegExp(r'5 % left')), findsWidgets);
      semantics.dispose();
    });

    testWidgets('the income row opens Envelopes', (tester) async {
      await pumpAlex(tester);
      await tester.tap(findAmount('to allocate'));
      await settle(tester);
      expect(find.byTooltip('New envelope'), findsOneWidget);
    });

    testWidgets('over-allocated: its wording in red', (tester) async {
      // 2 445 € in envelopes for 2 400 € of income.
      await pumpAlex(tester, rent: 1850);
      expect(
        findAmount('Income €2,400.00 · €45.00 over-allocated', exact: true),
        findsOneWidget,
      );
    });
  });

  group('envelope cards (R5 to R8, R17; AC5)', () {
    testWidgets('what is left with its word, the line under the bar', (
      tester,
    ) async {
      await pumpAlex(tester);

      expect(inCard('Rent', find.text('€0.00 left')), findsOneWidget);
      expect(
        inCard('Rent', find.text('€850.00 spent of €850.00')),
        findsOneWidget,
      );
      expect(inCard('Groceries', find.text('€41.60 left')), findsOneWidget);
      expect(inCard('Groceries', find.text('Near the limit')), findsOneWidget);
      expect(inCard('Outings', find.text('€22.50 over')), findsOneWidget);
      expect(inCard('Outings', find.text('Overspent')), findsOneWidget);
      expect(
        inCard('Outings', find.text('€172.50 spent of €150.00')),
        findsOneWidget,
      );
      expect(
        inCard('Misc', find.text('€18.90 spent of €80.00')),
        findsOneWidget,
      );
      expect(inCard('Misc', find.text('€61.10 left')), findsOneWidget);
    });

    testWidgets('Subscriptions is on track: its payments are planned', (
      tester,
    ) async {
      await pumpAlex(tester);

      expect(inCard('Subscriptions', find.text('€4.53 left')), findsOneWidget);
      expect(
        inCard('Subscriptions', find.text('€13.49 spent · €26.98 to come')),
        findsOneWidget,
      );
      expect(
        inCard('Subscriptions', find.text('Near the limit')),
        findsNothing,
      );
    });

    testWidgets('screen readers read one sentence per card', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpAlex(tester);

      for (final sentence in [
        'Groceries, €41.60 left of €320.00, near the limit',
        'Subscriptions, €4.53 left of €45.00, €26.98 to come, on track',
        'Outings, €22.50 over its €150.00, overspent',
      ]) {
        expect(find.bySemanticsLabel(sentence), findsOneWidget);
      }
      semantics.dispose();
    });
  });

  group('the rows of Envelopes (R9; AC6)', () {
    testWidgets('the amount with its word, the status under it', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpAlex(tester);
      await tester.tap(navItem('Envelopes'));
      await settle(tester);

      expect(find.text('€41.60 left'), findsOneWidget);
      expect(find.text('€22.50 over'), findsOneWidget);
      expect(find.text('€4.53 left'), findsOneWidget);
      expect(find.text('€320.00 per period'), findsOneWidget);
      expect(find.text('Near the limit'), findsOneWidget);
      expect(find.text('Overspent'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          'Subscriptions, €4.53 left of €45.00, €26.98 to come, on track',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Outings, €22.50 over its €150.00, overspent'),
        findsOneWidget,
      );
      semantics.dispose();
    });
  });

  group("an envelope's screen (R10, R11; AC6)", () {
    testWidgets('Groceries: LEFT, the spent line, the amount per day', (
      tester,
    ) async {
      await pumpAlex(tester);
      await openEnvelope(tester, 'Groceries');

      expect(find.text('LEFT'), findsOneWidget);
      expect(findAmount('€41.60', exact: true), findsOneWidget);
      expect(find.text('€278.40 spent of €320.00'), findsOneWidget);
      expect(
        find.text('€41.60 left for 25 days, about €1.66 a day'),
        findsOneWidget,
      );

      // November, a past period: no amount per day.
      await tester.tap(find.byTooltip('Previous period'));
      await settle(tester);
      expect(find.textContaining('a day'), findsNothing);
      expect(find.textContaining('left for'), findsNothing);
    });

    testWidgets('Outings: OVER, the amount over, no amount per day', (
      tester,
    ) async {
      await pumpAlex(tester);
      await openEnvelope(tester, 'Outings');

      expect(find.text('OVER'), findsOneWidget);
      expect(find.text('LEFT'), findsNothing);
      expect(findAmount('€22.50', exact: true), findsOneWidget);
      expect(find.text('€172.50 spent of €150.00'), findsOneWidget);
      expect(find.textContaining('left for'), findsNothing);
    });

    testWidgets('Subscriptions: spent and to come, of its allocation', (
      tester,
    ) async {
      await pumpAlex(tester);
      await openEnvelope(tester, 'Subscriptions');

      expect(
        find.text('€13.49 spent · €26.98 to come, of €45.00'),
        findsOneWidget,
      );
      expect(
        find.text('€4.53 left for 25 days, about €0.18 a day'),
        findsOneWidget,
      );
    });

    testWidgets('Rent, nothing left: no amount per day', (tester) async {
      await pumpAlex(tester);
      await openEnvelope(tester, 'Rent');
      expect(find.text('€850.00 spent of €850.00'), findsOneWidget);
      expect(find.textContaining('left for'), findsNothing);
    });

    testWidgets('on the last day of the period: what is left for today', (
      tester,
    ) async {
      // Periods from the 8th: 7 December is the last day.
      await pumpAlex(tester, periodStartDay: 8);
      await openEnvelope(tester, 'Groceries');
      expect(find.text('€41.60 left for today'), findsOneWidget);
    });

    testWidgets('in French', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester, plan: alexPlan(), seed: spend);
      await openEnvelope(tester, 'Groceries');
      expect(find.text('RESTE'), findsOneWidget);
      expect(
        findAmount(
          'Reste 41,60 € pour 25 jours, soit environ 1,66 € par jour',
          exact: true,
        ),
        findsOneWidget,
      );
    });
  });

  group('200 % text (R18; AC9)', () {
    void largeText(WidgetTester tester) {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }

    testWidgets('Home: the amounts one under the other, the chevron at the '
        'end of the income row, cards of a row the same height', (
      tester,
    ) async {
      largeText(tester);
      await pumpAlex(tester);
      expect(tester.takeException(), isNull);

      final spent = tester.getRect(
        findAmount('€1,333.29 spent · €26.98 to come', exact: true),
      );
      final envelopes = tester.getRect(
        findAmount('of €1,445.00 in envelopes', exact: true),
      );
      expect(envelopes.top, greaterThanOrEqualTo(spent.bottom));

      final income = tester.getRect(findAmount('to allocate'));
      final chevron = tester.getRect(
        find.descendant(
          of: find.ancestor(
            of: findAmount('to allocate'),
            matching: find.byType(Row),
          ),
          matching: find.byIcon(Icons.chevron_right_rounded),
        ),
      );
      expect(chevron.left, greaterThanOrEqualTo(income.right));

      await tester.scrollUntilVisible(card('Subscriptions'), 200);
      await tester.pumpAndSettle();
      expect(
        tester.getSize(card('Subscriptions')).height,
        tester.getSize(card('Outings')).height,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Envelopes and an envelope screen', (tester) async {
      largeText(tester);
      await pumpAlex(tester);
      await openEnvelope(tester, 'Subscriptions');
      expect(find.textContaining('a day'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      await tester.tap(navItem('Envelopes'));
      await settle(tester);
      await tester.scrollUntilVisible(find.text('€4.53 left'), 200);
      expect(find.text('€4.53 left'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
