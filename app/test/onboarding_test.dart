// Spec 0003, part 1: the welcome screen and the three steps of the quick
// start.
import 'dart:convert';
import 'dart:io';

import 'package:envelo/src/features/setup/onboarding_screen.dart';
import 'package:envelo/src/shell/floating_nav_bar.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Finder _button(String label) => find.widgetWithText(FilledButton, label);

bool _enabled(WidgetTester tester, String label) =>
    tester.widget<FilledButton>(_button(label)).onPressed != null;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await settle(tester);
}

Finder get _nameField => find.byType(TextField).at(0);
Finder get _incomeField => find.byType(TextField).at(1);

/// The row of the envelope called [name], in step 3.
Finder _row(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(Material)).first;

Finder _amountOf(String name) =>
    find.descendant(of: _row(name), matching: find.byType(TextField));

/// The suggested envelopes, in French.
const _frenchTemplates = [
  'Loyer',
  'Courses',
  'Transports',
  'Sorties',
  'Énergie',
  'Internet & téléphone',
  'Abonnements',
  'Santé',
  'Assurances',
  'Impôts',
  'Cadeaux',
  'Épargne',
];

/// Scrolls the step's list until [finder] is built and on screen, down or
/// [up].
Future<void> _scrollTo(
  WidgetTester tester,
  Finder finder, {
  bool up = false,
}) async {
  await tester.scrollUntilVisible(
    finder,
    up ? -200 : 200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

/// From the welcome screen to step 3 with [name] and [income], and the 1st
/// of the month.
Future<void> _toEnvelopes(
  WidgetTester tester, {
  String name = 'Alex',
  String income = '2400',
}) async {
  await _tap(tester, _button('Commencer'));
  await tester.enterText(_nameField, name);
  await tester.enterText(_incomeField, income);
  await settle(tester);
  await _tap(tester, _button('Suivant'));
  await _tap(tester, _button('Suivant'));
}

void main() {
  group('the whole quick start (AC1, AC6)', () {
    testWidgets('with the defaults: a first name, an income, and Next', (
      tester,
    ) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester);
      expect(
        find.text('Votre budget, une enveloppe à la fois'),
        findsOneWidget,
      );

      await _tap(tester, _button('Commencer'));
      expect(find.text('Commençons par vous'), findsOneWidget);
      expect(find.text('ÉTAPE 1 SUR 3'), findsOneWidget);
      await tester.enterText(_nameField, 'Alex');
      await tester.enterText(_incomeField, '2400');
      await settle(tester);
      await _tap(tester, _button('Suivant'));

      expect(find.text('Quand votre budget repart-il ?'), findsOneWidget);
      expect(find.text('ÉTAPE 2 SUR 3'), findsOneWidget);
      await _tap(tester, _button('Suivant'));

      expect(find.text('Répartissez-le en enveloppes'), findsOneWidget);
      expect(find.text('ÉTAPE 3 SUR 3'), findsOneWidget);
      expect(findAmount('Reste à allouer : 430,00 €'), findsOneWidget);
      await _tap(tester, _button('C’est parti'));

      expect(find.text('DISPONIBLE'), findsOneWidget);
      expect(find.byType(FloatingNavBar), findsOneWidget);
      // Home suggests the rest (R7).
      expect(find.text('TERMINEZ LA CONFIGURATION'), findsOneWidget);
      expect(app.preferences.getBool('finishSetup.active'), isTrue);

      // The same budget as the old setup for the same answers: one member
      // named with the first name, with the whole income.
      final snapshot = (await tester.runAsync(app.repository.loadSnapshot))!;
      expect(snapshot.members.single.name, 'Alex');
      expect(snapshot.settings.periodRule.startDay, 1);
      final summary = BudgetEngine.summarize(
        snapshot.data,
        snapshot.periodOf(testToday),
        today: testToday,
      );
      // Spec 0016, AC22: Insurance 3 %, Taxes 2 % and Gifts at 0 € among
      // the suggestions: 1,970 € allocated, 430 € left.
      expect(summary.income, eur(2400));
      expect(summary.allocated, eur(1970));
      expect(snapshot.data.envelopes.map((e) => e.name), [
        ..._frenchTemplates,
        'Divers',
      ]);
      final allocations = {
        for (final envelope in summary.envelopes)
          envelope.envelope.name: envelope.allocated,
      };
      expect(allocations, {
        'Loyer': eur(720),
        'Courses': eur(290),
        'Transports': eur(190),
        'Sorties': eur(140),
        'Énergie': eur(100),
        'Internet & téléphone': eur(70),
        'Abonnements': eur(50),
        'Santé': eur(50),
        'Assurances': eur(70),
        'Impôts': eur(50),
        'Cadeaux': eur(0),
        'Épargne': eur(240),
        'Divers': eur(0),
      });
    });

    testWidgets('paid on the 25th: the period starts on payday', (
      tester,
    ) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester);
      await _tap(tester, _button('Commencer'));
      await tester.enterText(_nameField, 'Alex');
      await tester.enterText(_incomeField, '2400');
      await settle(tester);
      await _tap(tester, _button('Suivant'));

      await _tap(tester, find.text('Le jour de la paie'));
      await _tap(tester, find.text('25'));
      await _tap(tester, _button('Suivant'));
      await _tap(tester, _button('C’est parti'));

      final snapshot = (await tester.runAsync(app.repository.loadSnapshot))!;
      expect(snapshot.settings.periodRule.startDay, 25);
      expect(snapshot.data.incomes.single.payDay, 25);
      expect(snapshot.periodOf(testToday).start, d('2026-11-25'));
    });
  });

  group('step 1, you (R2, AC8)', () {
    testWidgets('Next waits for a first name and an income', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester);
      await _tap(tester, _button('Commencer'));
      expect(_enabled(tester, 'Suivant'), isFalse);

      await tester.enterText(_nameField, '   ');
      await tester.enterText(_incomeField, '2400');
      await settle(tester);
      expect(find.text('Indiquez votre prénom'), findsOneWidget);
      expect(_enabled(tester, 'Suivant'), isFalse);

      await tester.enterText(_nameField, 'Zoé');
      await tester.enterText(_incomeField, '0');
      await settle(tester);
      expect(find.text('Indiquez votre prénom'), findsNothing);
      expect(_enabled(tester, 'Suivant'), isFalse);

      await tester.enterText(_incomeField, '1 999,99');
      await settle(tester);
      expect(_enabled(tester, 'Suivant'), isTrue);
    });

    testWidgets('a first name is kept as typed, trimmed, up to 50', (
      tester,
    ) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester);
      await _tap(tester, _button('Commencer'));
      await tester.enterText(_nameField, '  Jean-Luc  ');
      await tester.enterText(_incomeField, '2400');
      await settle(tester);
      await _tap(tester, _button('Suivant'));
      await _tap(tester, _button('Suivant'));
      await _tap(tester, _button('C’est parti'));

      final snapshot = (await tester.runAsync(app.repository.loadSnapshot))!;
      expect(snapshot.members.single.name, 'Jean-Luc');

      expect(maxFirstNameLength, 50);
    });
  });

  group('step 2, period (R3, AC3)', () {
    Future<void> toPeriod(WidgetTester tester) async {
      setLargeScreen(tester);
      await pumpApp(tester);
      await _tap(tester, _button('Commencer'));
      await tester.enterText(_nameField, 'Alex');
      await tester.enterText(_incomeField, '2400');
      await settle(tester);
      await _tap(tester, _button('Suivant'));
    }

    testWidgets('the next start date, for each choice', (tester) async {
      await toPeriod(tester);
      // Today is Monday 7 December 2026.
      expect(
        find.text('Prochaine période le vendredi 1 janvier'),
        findsOneWidget,
      );

      await _tap(tester, find.text('Le jour de la paie'));
      // A day has to be chosen before going on.
      expect(_enabled(tester, 'Suivant'), isFalse);
      expect(find.textContaining('Prochaine période'), findsNothing);

      final expected = {
        '25': 'Prochaine période le vendredi 25 décembre',
        '7': 'Prochaine période le jeudi 7 janvier',
        '8': 'Prochaine période le mardi 8 décembre',
        '29': 'Prochaine période le mardi 29 décembre',
        '31': 'Prochaine période le jeudi 31 décembre',
      };
      for (final MapEntry(key: day, value: line) in expected.entries) {
        await _tap(tester, find.text(day));
        expect(find.text(line), findsOneWidget, reason: 'day $day');
        expect(_enabled(tester, 'Suivant'), isTrue);
      }
      // Days 29 to 31: the last day of shorter months.
      expect(
        find.text('Les mois plus courts, le dernier jour du mois est utilisé.'),
        findsOneWidget,
      );
    });
  });

  group('step 3, envelopes (R4, AC4)', () {
    testWidgets('the counter follows every change', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester);
      await _toEnvelopes(tester);
      expect(findAmount('Reste à allouer : 430,00 €'), findsOneWidget);

      // The spec's example: Outings at 0 (spec 0017, R4: no envelope is
      // dropped), Groceries raised to 350 €.
      await _scrollTo(tester, find.text('Sorties'));
      await tester.enterText(_amountOf('Sorties'), '0');
      await settle(tester);
      expect(findAmount('Reste à allouer : 570,00 €'), findsOneWidget);
      await _scrollTo(tester, find.text('Loyer'), up: true);
      await tester.enterText(_amountOf('Courses'), '350');
      await settle(tester);
      expect(findAmount('Reste à allouer : 510,00 €'), findsOneWidget);

      await tester.enterText(_amountOf('Loyer'), '1500');
      await settle(tester);
      expect(findAmount('270,00 € de trop'), findsOneWidget);
    });

    testWidgets('no switch: every envelope is created, Misc always there '
        '(spec 0017, R4)', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester);
      await _toEnvelopes(tester);

      expect(find.byType(Switch), findsNothing);
      expect(
        find.text(
          'Les montants sont des suggestions : modifiez-les. Une enveloppe '
          'laissée à 0 n’apparaît pas sur l’accueil tant que vous ne '
          'l’utilisez pas.',
        ),
        findsOneWidget,
      );
      await _scrollTo(tester, find.text('Divers'));
      expect(_amountOf('Divers'), findsNothing);
    });

    testWidgets('every envelope at 0: all are created, at 0', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester);
      await _toEnvelopes(tester);
      for (final name in _frenchTemplates) {
        await _scrollTo(tester, find.text(name));
        await tester.enterText(_amountOf(name), '');
        await tester.pump();
      }
      await settle(tester);
      expect(findAmount('Reste à allouer : 2 400,00 €'), findsOneWidget);
      await _tap(tester, _button('C’est parti'));

      final snapshot = (await tester.runAsync(app.repository.loadSnapshot))!;
      expect(snapshot.data.envelopes.map((e) => e.name), [
        ..._frenchTemplates,
        'Divers',
      ]);
      final summary = BudgetEngine.summarize(
        snapshot.data,
        snapshot.periodOf(testToday),
        today: testToday,
      );
      expect(summary.allocated, eur(0));
      // Home shows Misc alone (spec 0017, R17, edge cases).
      expect(summary.usedEnvelopes.map((e) => e.envelope.name), ['Divers']);
    });

    testWidgets('an envelope renamed, one added', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester);
      await _toEnvelopes(tester);

      await _tap(tester, find.text('Loyer'));
      await tester.enterText(find.byType(TextField).last, 'Logement');
      await _tap(tester, find.text('Enregistrer'));
      expect(find.text('Logement'), findsOneWidget);

      await _scrollTo(tester, find.text('Ajouter une enveloppe'));
      await _tap(tester, find.text('Ajouter une enveloppe'));
      await tester.enterText(find.byType(TextField).last, 'Vacances');
      await _tap(tester, find.widgetWithText(FilledButton, 'Ajouter'));
      await tester.enterText(_amountOf('Vacances'), '100');
      await settle(tester);
      expect(findAmount('Reste à allouer : 330,00 €'), findsOneWidget);

      await _tap(tester, _button('C’est parti'));
      final snapshot = (await tester.runAsync(app.repository.loadSnapshot))!;
      final names = snapshot.data.envelopes.map((e) => e.name);
      expect(names, containsAll(['Logement', 'Vacances', 'Divers']));
      expect(names, isNot(contains('Loyer')));
    });

    testWidgets('a large income is suggested without overflow', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester);
      await _toEnvelopes(tester, income: '1000000');
      expect(findAmount('Reste à allouer : 180 000,00 €'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('moving around (R6, AC5)', () {
    testWidgets('Back keeps every answer', (tester) async {
      setLargeScreen(tester);
      await pumpApp(tester);
      await _toEnvelopes(tester);
      await tester.enterText(_amountOf('Courses'), '350');
      await settle(tester);

      await _tap(tester, find.byTooltip('Retour'));
      expect(find.text('Quand votre budget repart-il ?'), findsOneWidget);
      await _tap(tester, find.byTooltip('Retour'));
      expect(find.text('Alex'), findsOneWidget);
      expect(find.text('2400'), findsOneWidget);

      await _tap(tester, _button('Suivant'));
      await _tap(tester, _button('Suivant'));
      // What was typed is kept; the rest still follows the income.
      expect(find.text('350'), findsOneWidget);
      expect(findAmount('Reste à allouer : 370,00 €'), findsOneWidget);
    });

    testWidgets('closing the app before Start saves nothing', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester);
      await _toEnvelopes(tester);

      await restartApp(tester, app);
      expect(
        find.text('Votre budget, une enveloppe à la fois'),
        findsOneWidget,
      );
      expect(await tester.runAsync(app.repository.loadSnapshot), isNull);
    });
  });

  group('language and currency (R1, AC2)', () {
    testWidgets('from the phone: English in the United States, in dollars', (
      tester,
    ) async {
      tester.platformDispatcher.localeTestValue = const Locale('en', 'US');
      tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      setLargeScreen(tester);
      await pumpApp(tester, locale: null);

      expect(find.text('Your budget, one envelope at a time'), findsOneWidget);
      expect(find.text(r'English · $'), findsOneWidget);
    });

    testWidgets('any other phone: English and euros', (tester) async {
      tester.platformDispatcher.localeTestValue = const Locale('de', 'DE');
      tester.platformDispatcher.localesTestValue = const [Locale('de', 'DE')];
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      setLargeScreen(tester);
      await pumpApp(tester, locale: null);

      expect(find.text('Your budget, one envelope at a time'), findsOneWidget);
      expect(find.text('English · €'), findsOneWidget);
    });

    testWidgets('changed on Welcome: the steps follow', (tester) async {
      tester.platformDispatcher.localeTestValue = const Locale('en', 'US');
      tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      setLargeScreen(tester);
      final app = await pumpApp(tester, locale: null);

      await _tap(tester, find.text(r'English · $'));
      expect(find.text('Language and currency'), findsOneWidget);
      await _tap(tester, find.text('Français'));
      await _tap(tester, find.text('€ EUR'));
      await tester.tapAt(const Offset(10, 10));
      await settle(tester);
      expect(find.text('Français · €'), findsOneWidget);
      expect(
        find.text('Votre budget, une enveloppe à la fois'),
        findsOneWidget,
      );

      await _toEnvelopes(tester);
      // Suggested envelopes in French, amounts in euros.
      expect(find.text('Courses'), findsOneWidget);
      expect(findAmount('Reste à allouer : 430,00 €'), findsOneWidget);
      await _tap(tester, _button('C’est parti'));

      final snapshot = (await tester.runAsync(app.repository.loadSnapshot))!;
      expect(snapshot.currency, Currency.eur);
    });
  });

  test('defaultCurrencyFor', () {
    expect(defaultCurrencyFor(const Locale('fr', 'FR')), Currency.eur);
    expect(defaultCurrencyFor(const Locale('en', 'US')), Currency.usd);
    expect(defaultCurrencyFor(const Locale('en', 'GB')), Currency.eur);
    expect(defaultCurrencyFor(const Locale('fr')), Currency.eur);
  });

  test('every string exists in English and French (AC9)', () {
    Set<String> keys(String language) => {
      for (final key in (jsonDecode(
        File('lib/l10n/app_$language.arb').readAsStringSync(),
      ) as Map<String, dynamic>).keys)
        if (!key.startsWith('@')) key,
    };
    expect(keys('fr'), keys('en'));
  });
}
