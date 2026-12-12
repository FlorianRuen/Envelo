// Spec 0002, part 2: the shared widgets of R15, their motion (R19, R20) and
// screen reader labels (R23).
import 'package:envelo/l10n/app_localizations.dart';
import 'package:envelo/src/theme/app_theme.dart';
import 'package:envelo/src/theme/envelope_palette.dart';
import 'package:envelo/src/widgets/amount_keypad.dart';
import 'package:envelo/src/widgets/amount_row.dart';
import 'package:envelo/src/widgets/budget_progress_bar.dart';
import 'package:envelo/src/widgets/empty_state.dart';
import 'package:envelo/src/widgets/envelope_card.dart';
import 'package:envelo/src/widgets/envelope_visuals.dart';
import 'package:envelo/src/widgets/hero_amount.dart';
import 'package:envelo/src/widgets/section_header.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

/// [child] in a screen of the app's theme, in [language], with animations
/// on or off.
Future<void> pumpHost(
  WidgetTester tester,
  Widget child, {
  String language = 'en',
  bool animations = true,
}) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light(),
    locale: Locale(language),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: !animations),
      child: app!,
    ),
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  ),
);

EnvelopeSummary groceries({
  num spent = 278.40,
  num upcoming = 0,
  num plannedTaken = 0,
  num allocated = 320,
}) => EnvelopeSummary(
  envelope: const Envelope(id: 'g', name: 'Groceries', icon: 'groceries'),
  allocated: eur(allocated),
  spent: eur(spent),
  upcoming: eur(upcoming),
  plannedTaken: eur(plannedTaken),
);

/// The width factors of a progress bar (spec 0019, R8): (what is left and
/// to come, the lighter part; what is left, the solid part).
(double, double) barShares(WidgetTester tester) {
  final boxes = tester
      .widgetList<FractionallySizedBox>(
        find.descendant(
          of: find.byType(BudgetProgressBar),
          matching: find.byType(FractionallySizedBox),
        ),
      )
      .toList();
  return (boxes[0].widthFactor!, boxes[1].widthFactor!);
}

void main() {
  group('EnvelopeCard', () {
    testWidgets('near the limit: what is left, the status word, one label', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpHost(tester, EnvelopeCard(summary: groceries()));
      await tester.pumpAndSettle();

      expect(find.text('€41.60 left'), findsOneWidget);
      expect(find.text('€278.40 spent of €320.00'), findsOneWidget);
      expect(find.text('Near the limit'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          'Groceries, €41.60 left of €320.00, near the limit',
        ),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('on track: no status word', (tester) async {
      await pumpHost(tester, EnvelopeCard(summary: groceries(spent: 100)));
      expect(find.text('€220.00 left'), findsOneWidget);
      expect(find.text('On track'), findsNothing);
    });

    testWidgets('overspent: the amount over, without a minus sign, in red', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpHost(tester, EnvelopeCard(summary: groceries(spent: 342.50)));
      expect(find.text('€22.50 over'), findsOneWidget);
      expect(find.text('Overspent'), findsOneWidget);
      expect(find.text('€342.50 spent of €320.00'), findsOneWidget);
      final span = tester.widget<Text>(find.text('€22.50 over')).textSpan!;
      final amount = (span as TextSpan).children!.firstWhere(
        (s) => s.toPlainText() == '€22.50',
      );
      expect(amount.style?.color, BudgetColors.light.overspent);
      expect(
        find.bySemanticsLabel('Groceries, €22.50 over its €320.00, overspent'),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('payments to come: spent and to come, said in full', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpHost(
        tester,
        EnvelopeCard(summary: groceries(spent: 100, upcoming: 50)),
      );
      expect(find.text('€170.00 left'), findsOneWidget);
      expect(find.text('€100.00 spent · €50.00 to come'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          'Groceries, €170.00 left of €320.00, €50.00 to come, on track',
        ),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('planned payments set aside are not a warning (ADR 0014)', (
      tester,
    ) async {
      // Car: 60 €, its insurance of 55.30 € to come, nothing spent.
      await pumpHost(
        tester,
        EnvelopeCard(
          summary: groceries(allocated: 60, spent: 0, upcoming: 55.30),
        ),
      );
      expect(find.text('€4.70 left'), findsOneWidget);
      expect(find.text('Near the limit'), findsNothing);
    });

    testWidgets('in French', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpHost(
        tester,
        EnvelopeCard(summary: groceries()),
        language: 'fr',
      );
      expect(find.text('Bientôt à sec'), findsOneWidget);
      expect(findAmount('Reste 41,60 €', exact: true), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          RegExp(r'^Groceries, il reste 41,60.€ sur 320,00.€, bientôt à sec$'),
        ),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('a long name takes two lines, then an ellipsis', (
      tester,
    ) async {
      await pumpHost(
        tester,
        SizedBox(
          width: 200,
          child: EnvelopeCard(
            summary: EnvelopeSummary(
              envelope: const Envelope(
                id: 'x',
                name: 'Weekend trips to the seaside with the whole family',
              ),
              allocated: eur(100),
              spent: eur(10),
              upcoming: eur(0),
            ),
          ),
        ),
      );
      final name = tester.widget<Text>(find.textContaining('Weekend trips'));
      expect(name.maxLines, 2);
      expect(name.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping it calls onTap', (tester) async {
      var taps = 0;
      await pumpHost(
        tester,
        EnvelopeCard(summary: groceries(), onTap: () => taps++),
      );
      await tester.tap(find.byType(EnvelopeCard));
      expect(taps, 1);
    });
  });

  group('BudgetProgressBar, a gauge of what is left (spec 0019, R8)', () {
    Future<(double, double)> shares(
      WidgetTester tester,
      EnvelopeSummary summary,
    ) async {
      await pumpHost(
        tester,
        BudgetProgressBar(summary: summary),
        animations: false,
      );
      await tester.pump();
      return barShares(tester);
    }

    testWidgets('fills when it appears: left, then to come', (tester) async {
      await pumpHost(
        tester,
        BudgetProgressBar(summary: groceries(spent: 160, upcoming: 80)),
      );
      expect(barShares(tester), (0.0, 0.0));
      await tester.pumpAndSettle();
      // 80 € left of 320 €, 80 € more to come.
      expect(barShares(tester), (0.5, 0.25));
    });

    testWidgets('with animations off, it is full at once (R20)', (
      tester,
    ) async {
      expect(await shares(tester, groceries(spent: 160, upcoming: 80)), (
        0.5,
        0.25,
      ));
    });

    testWidgets('shorter after an expense, the same once a planned payment '
        'is taken (AC7)', (tester) async {
      final before = await shares(tester, groceries(spent: 160, upcoming: 80));
      final expense = await shares(tester, groceries(spent: 192, upcoming: 80));
      expect(expense.$2, lessThan(before.$2));
      final taken = await shares(
        tester,
        groceries(spent: 240, plannedTaken: 80),
      );
      expect(taken.$2, before.$2);
      expect(taken.$1, taken.$2);
    });

    testWidgets('empty when overspent or with no allocation, full above it', (
      tester,
    ) async {
      expect(await shares(tester, groceries(spent: 400)), (0.0, 0.0));
      expect(await shares(tester, groceries(spent: 300, upcoming: 40)), (
        0.0,
        0.0,
      ));
      expect(await shares(tester, groceries(allocated: 0, spent: 0)), (
        0.0,
        0.0,
      ));
      expect(await shares(tester, groceries(spent: -20)), (1.0, 1.0));
    });

    testWidgets('reads the share left, rounded down (R17)', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpHost(tester, BudgetProgressBar(summary: groceries()));
      expect(find.bySemanticsLabel('13 % left'), findsOneWidget);
      // 1 € of 320 €: under 1 %, read as 1 %.
      await pumpHost(tester, BudgetProgressBar(summary: groceries(spent: 319)));
      expect(find.bySemanticsLabel('1 % left'), findsOneWidget);
      await pumpHost(tester, BudgetProgressBar(summary: groceries(spent: 400)));
      expect(find.bySemanticsLabel('0 % left'), findsOneWidget);
      await pumpHost(
        tester,
        BudgetProgressBar(summary: groceries(allocated: 0, spent: 0)),
      );
      expect(find.bySemanticsLabel('0 % left'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('HeroAmount', () {
    /// The span of the amount: Text.rich puts it under the default style.
    TextSpan amountSpan(WidgetTester tester) {
      var span =
          tester
                  .widget<RichText>(
                    find
                        .descendant(
                          of: find.byType(HeroAmount),
                          matching: find.byType(RichText),
                        )
                        .first,
                  )
                  .text
              as TextSpan;
      while (span.children?.length == 1) {
        span = span.children!.single as TextSpan;
      }
      return span;
    }

    String spans(WidgetTester tester) => [
      for (final span in amountSpan(tester).children!)
        '[${(span as TextSpan).text}]',
    ].join();

    testWidgets('cents are a separate, smaller span', (tester) async {
      await pumpHost(
        tester,
        HeroAmount(amount: eur(1245.30), caption: 'left to spend'),
        language: 'fr',
      );
      expect(spans(tester), '[1 245][,30][ ][€]');
      expect(find.text('left to spend'), findsOneWidget);

      final amount = amountSpan(tester);
      final theme = Theme.of(tester.element(find.byType(HeroAmount)));
      expect(
        amount.children![1].style!.fontSize,
        lessThan(theme.textTheme.displaySmall!.fontSize!),
      );
      // Spec 0004, R5: the currency in the muted colour.
      expect(
        (amount.children![3] as TextSpan).style!.color,
        theme.colorScheme.onSurfaceVariant,
      );
    });

    testWidgets('in English, the currency comes first', (tester) async {
      await pumpHost(tester, HeroAmount(amount: eur(1245.30)));
      expect(spans(tester), '[€][1,245][.30][]');
    });

    testWidgets('a very large amount shrinks instead of being cut off', (
      tester,
    ) async {
      await pumpHost(
        tester,
        SizedBox(width: 200, child: HeroAmount(amount: eur(123456789))),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(HeroAmount)).width, lessThan(201));
    });

    testWidgets('counts to its new value (R19)', (tester) async {
      await pumpHost(tester, HeroAmount(amount: eur(100)));
      expect(spans(tester), '[€][100][.00][]');

      await pumpHost(tester, HeroAmount(amount: eur(50)));
      await tester.pump(const Duration(milliseconds: 100));
      final midway = spans(tester);
      expect(midway, isNot('[€][100][.00][]'));
      expect(midway, isNot('[€][50][.00][]'));

      await tester.pumpAndSettle();
      expect(spans(tester), '[€][50][.00][]');
    });

    testWidgets('changes at once with animations off (R20)', (tester) async {
      await pumpHost(tester, HeroAmount(amount: eur(100)), animations: false);
      await pumpHost(tester, HeroAmount(amount: eur(50)), animations: false);
      await tester.pump();
      expect(spans(tester), '[€][50][.00][]');
    });
  });

  group('keypad (spec 0004, R14)', () {
    String typeKeys(String keys) {
      var typed = '';
      for (final k in keys.split('')) {
        typed = keypadInput(typed, switch (k) {
          '.' => const SeparatorKey(),
          '<' => const DeleteKey(),
          _ => DigitKey(int.parse(k)),
        });
      }
      return typed;
    }

    test('digits, separator and delete', () {
      expect(typeKeys('23.40'), '23.40');
      expect(typeKeys('23.4<'), '23.');
      expect(typeKeys('23.4<<'), '23');
      expect(typeKeys('<'), '');
    });

    test('at most 2 decimals and 9 digits before them', () {
      expect(typeKeys('1.234'), '1.23');
      expect(typeKeys('1234567890'), '123456789');
      expect(typeKeys('1..5'), '1.5');
    });

    test('no leading zero; the separator first gives "0."', () {
      expect(typeKeys('007'), '7');
      expect(typeKeys('.5'), '0.5');
      expect(typeKeys('0.05'), '0.05');
    });

    test('as money, and back', () {
      expect(keypadAmount('', Currency.eur), eur(0));
      expect(keypadAmount('23.4', Currency.eur), eur(23.40));
      expect(keypadAmount('0.', Currency.eur), eur(0));
      expect(keypadAmount('123456789.99', Currency.eur), eur(123456789.99));
      expect(keypadText(eur(23.40)), '23.4');
      expect(keypadText(eur(12)), '12');
      expect(keypadText(eur(0.05)), '0.05');
    });

    testWidgets('keys read their digit, and "Delete"', (tester) async {
      final semantics = tester.ensureSemantics();
      final keys = <KeypadKey>[];
      await pumpHost(tester, AmountKeypad(onKey: keys.add), language: 'fr');

      await tester.tap(find.bySemanticsLabel('7'));
      await tester.tap(find.bySemanticsLabel(','));
      await tester.tap(find.bySemanticsLabel('Effacer'));
      expect(keys, [isA<DigitKey>(), isA<SeparatorKey>(), isA<DeleteKey>()]);
      expect((keys.first as DigitKey).digit, 7);
      // At least 48 high, for touch.
      expect(
        tester.getSize(find.bySemanticsLabel('7')).height,
        greaterThanOrEqualTo(48),
      );
      semantics.dispose();
    });

    testWidgets('the amount as typed, with the currency where the language '
        'puts it', (tester) async {
      await pumpHost(
        tester,
        const TypedAmount(typed: '1234.5', currency: Currency.eur),
        language: 'fr',
      );
      expect(findAmount('1 234,5 €', exact: true), findsOneWidget);

      await pumpHost(
        tester,
        const TypedAmount(typed: '', currency: Currency.eur),
      );
      expect(findAmount('€0', exact: true), findsOneWidget);
    });
  });

  testWidgets('AmountRow: label, secondary line, amount', (tester) async {
    await pumpHost(
      tester,
      AmountRow(label: 'Salary', amount: eur(2400), secondary: 'Alex'),
    );
    expect(find.text('Salary'), findsOneWidget);
    expect(find.text('Alex'), findsOneWidget);
    expect(find.text('€2,400.00'), findsOneWidget);
  });

  testWidgets('SectionHeader: a header with its action', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await pumpHost(
      tester,
      SectionHeader(
        title: 'Envelopes',
        actionLabel: 'See all',
        onAction: () => taps++,
      ),
    );
    expect(
      tester.getSemantics(find.text('Envelopes')),
      matchesSemantics(label: 'Envelopes', isHeader: true),
    );
    await tester.tap(find.text('See all'));
    expect(taps, 1);
    semantics.dispose();
  });

  testWidgets('EmptyState: icon, sentence, action', (tester) async {
    var taps = 0;
    await pumpHost(
      tester,
      EmptyState(
        icon: Icons.receipt_long_rounded,
        title: 'No transactions yet',
        body: 'Add your first expense.',
        actionLabel: 'Add an expense',
        onAction: () => taps++,
      ),
    );
    await tester.tap(find.text('Add an expense'));
    expect(taps, 1);
  });

  testWidgets('EmptyState scrolls rather than overflows in a short space', (
    tester,
  ) async {
    await pumpHost(
      tester,
      const SizedBox(
        height: 200,
        child: EmptyState(
          icon: Icons.receipt_long_rounded,
          title: 'No transactions yet',
          body: 'Add your first expense.',
          actionLabel: 'Add an expense',
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  group('envelope icons (R18)', () {
    test('about 40, keeping every key of phase 1', () {
      const phase1 = [
        'home', 'groceries', 'restaurant', 'outings', 'tv', 'subscriptions', //
        'phone', 'internet', 'energy', 'transport', 'fuel', 'health', 'sport',
        'clothes', 'children', 'pets', 'gifts', 'travel', 'education',
        'savings', 'insurance', 'taxes', 'leisure', 'beauty', 'misc',
      ];
      expect(envelopeIcons.keys, containsAll(phase1));
      // The envelopes the bank import creates (spec 0009, R15; spec 0010,
      // R12): each can be chosen, with an icon of its own.
      const imported = ['cash', 'taxes', 'loans', 'insurance', 'bankFees'];
      expect(envelopeIcons.keys, containsAll(imported));
      final others = {
        for (final MapEntry(:key, :value) in envelopeIcons.entries)
          if (key != 'bankFees') value,
      };
      expect(others, isNot(contains(envelopeIcons['bankFees'])));
      expect(envelopeIcons.length, inInclusiveRange(38, 44));
    });

    test('AC16: Car has its own icon; Transport is drawn as a train (spec '
        '0016, R21)', () {
      expect(envelopeIcons['car'], Icons.directions_car_rounded);
      expect(envelopeIcons['transport'], Icons.train_rounded);
      expect(
        envelopeIconChoices['car']!.suggestedColor,
        envelopeIconChoices['transport']!.suggestedColor,
      );
      // Every envelope the import creates can be chosen, with an icon of
      // its own.
      for (final icon in newImportEnvelopes.values) {
        expect(envelopeIcons.keys, contains(icon));
        expect(
          envelopeIcons.entries.where(
            (e) => e.key != icon && e.value == envelopeIcons[icon],
          ),
          isEmpty,
          reason: icon,
        );
      }
    });

    test('rounded icons only', () {
      for (final MapEntry(:key, value: choice) in envelopeIconChoices.entries) {
        expect(
          choice.icon.fontFamily,
          'MaterialIcons',
          reason: '$key is not a built-in Material icon',
        );
      }
      // Rounded icons have their own code points; spot checks.
      expect(envelopeIcons['home'], Icons.home_rounded);
      expect(envelopeIcons['groceries'], Icons.shopping_cart_rounded);
      expect(envelopeIcon('unknown'), Icons.mail_rounded);
    });

    test('each suggests a colour of the palette', () {
      final palette = {for (final color in envelopePalette) color.stored};
      for (final MapEntry(:key, value: choice) in envelopeIconChoices.entries) {
        expect(palette, contains(choice.suggestedColor), reason: key);
      }
    });
  });
}
