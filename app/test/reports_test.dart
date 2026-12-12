// Spec 0013: Reports, and the last periods on an envelope's screen.
import 'package:envelo/src/features/envelopes/envelope_screen.dart';
import 'package:envelo/src/features/reports/reports_screen.dart';
import 'package:envelo/src/theme/app_theme.dart';
import 'package:envelo/src/widgets/period_bar_chart.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// The budget of the spec's examples: periods from the 1st, 2,400 € of
/// income, Rent 850 €, Groceries 400 € then 420 € from November, Outings
/// 150 €, Car 300 €.
SetupPlan _plan() => SetupPlan(
  currency: Currency.eur,
  periodStartDay: 1,
  defaultEnvelopeName: 'Misc',
  members: [
    MemberDraft(
      name: 'Alex',
      incomes: [IncomeDraft(label: 'Salary', amount: eur(2400))],
    ),
  ],
  envelopes: [
    EnvelopeDraft(name: 'Rent', allocation: eur(850), icon: 'home'),
    EnvelopeDraft(name: 'Groceries', allocation: eur(420), icon: 'groceries'),
    EnvelopeDraft(name: 'Outings', allocation: eur(150), icon: 'outings'),
    EnvelopeDraft(name: 'Car', allocation: eur(300), icon: 'transport'),
  ],
);

/// Adds July to November to the budget set up in December: the spending of
/// the spec's examples (July 1,380 €, August 1,650 €, September 1,320 €,
/// October 1,410 €, November 1,250 €), and December's 1,210 €.
Future<void> Function(BudgetRepository) _history({
  List<(String date, num amount, String envelope)> extra = const [],
}) => (repository) async {
  final snapshot = (await repository.loadSnapshot())!;
  final ids = {for (final e in snapshot.data.envelopes) e.name: e.id};
  final july = d('2026-07-01');
  for (final (name, amount) in [
    ('Rent', 850),
    ('Groceries', 400),
    ('Outings', 150),
    ('Car', 300),
    ('Misc', 0),
  ]) {
    await repository.setAllocation(ids[name]!, from: july, amount: eur(amount));
  }
  await repository.setAllocation(
    ids['Groceries']!,
    from: d('2026-11-01'),
    amount: eur(420),
  );
  await repository.setIncomeAmount(
    snapshot.data.incomes.single.id,
    from: july,
    amount: eur(2400),
  );

  Future<void> spend(String date, num amount, String envelope) =>
      repository.addTransaction(
        date: d(date),
        amount: eur(amount.abs()),
        envelopeId: ids[envelope]!,
        kind: amount < 0 ? TransactionKind.refund : TransactionKind.expense,
      );

  for (final (month, food, outings, rest) in [
    ('07', 380.20, 160, -10.20),
    ('08', 445.60, 190, 164.40),
    ('09', 412.10, 175, -117.10),
    ('10', 398.00, 182, -20),
    ('11', 390.10, 168, -158.10),
  ]) {
    await spend('2026-$month-03', 850, 'Rent');
    await spend('2026-$month-10', food, 'Groceries');
    await spend('2026-$month-20', outings, 'Outings');
    // A car repair in August, refunds in Misc otherwise.
    await spend('2026-$month-25', rest, month == '08' ? 'Car' : 'Misc');
  }
  await spend('2026-12-03', 850, 'Rent');
  await spend('2026-12-05', 278.40, 'Groceries');
  await spend('2026-12-06', 81.60, 'Outings');
  for (final (date, amount, envelope) in extra) {
    await spend(date, amount, envelope);
  }
};

Future<TestApp> _pumpWithHistory(
  WidgetTester tester, {
  List<(String date, num amount, String envelope)> extra = const [],
}) => pumpApp(
  tester,
  plan: _plan(),
  locale: 'en',
  seed: _history(extra: extra),
);

Future<void> _openReports(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Reports'));
  await settle(tester);
}

/// Groceries' screen, from Envelopes.
Future<void> _openGroceries(WidgetTester tester) async {
  setLargeScreen(tester);
  await tester.tap(navItem('Envelopes'));
  await settle(tester);
  await tester.tap(find.text('Groceries'));
  await settle(tester);
}

PeriodBarChart _chart(WidgetTester tester) =>
    tester.widget<PeriodBarChart>(find.byType(PeriodBarChart));

PeriodBarsPainter _painter(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.descendant(
                of: find.byType(PeriodBarChart),
                matching: find.byWidgetPredicate(
                  (w) => w is CustomPaint && w.painter is PeriodBarsPainter,
                ),
              ),
            )
            .painter!
        as PeriodBarsPainter;

/// Taps the bar whose screen reader label starts with [period].
Future<void> _tapBar(WidgetTester tester, String period) async {
  final bar = find.byWidgetPredicate(
    (w) =>
        w is Semantics &&
        w.properties.button == true &&
        (w.properties.label?.startsWith('$period,') ?? false),
  );
  await tester.ensureVisible(bar);
  await tester.pumpAndSettle();
  await tester.tap(bar);
  await settle(tester);
}

void main() {
  testWidgets('AC1, AC2: Home opens Reports on 6 periods, December '
      'selected, with the averages and the shares', (tester) async {
    await _pumpWithHistory(tester);
    await _openReports(tester);

    expect(find.byType(ReportsScreen), findsOneWidget);
    final capsule = tester.widget<SegmentedButton<int>>(
      find.byType(SegmentedButton<int>),
    );
    expect(capsule.selected, {6});

    final chart = _chart(tester);
    expect(
      [for (final b in chart.bars) b.label],
      ['Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
    );
    expect(chart.selected, 5);
    expect(chart.bars.any((b) => b.isOver), isFalse);

    expect(findAmount('Average €1,402.00 a period'), findsOneWidget);
    expect(findAmount('Average income €2,400.00'), findsOneWidget);
    expect(find.text('BY ENVELOPE'), findsOneWidget);
    expect(find.text('€850.00 · 70 %'), findsOneWidget);
    expect(find.text('€278.40 · 23 %'), findsOneWidget);
    expect(find.text('€81.60 · 6 %'), findsOneWidget);
    expect(find.text('of €420.00'), findsOneWidget);
    // Largest first.
    final rent = tester.getTopLeft(find.text('€850.00 · 70 %')).dy;
    final groceries = tester.getTopLeft(find.text('€278.40 · 23 %')).dy;
    final outings = tester.getTopLeft(find.text('€81.60 · 6 %')).dy;
    expect(rent < groceries && groceries < outings, isTrue);
  });

  testWidgets('AC3: a bar over its income in the overspent colour, the '
      'current one lighter', (tester) async {
    await _pumpWithHistory(tester, extra: [('2026-11-15', 1200, 'Car')]);
    await _openReports(tester);

    final context = tester.element(find.byType(ReportsScreen));
    final theme = Theme.of(context);
    final overspent = theme.extension<BudgetColors>()!.overspent;
    final colors = _painter(tester).colors;
    expect(_chart(tester).bars[4].isOver, isTrue);
    expect(colors[4], overspent);
    expect(colors[3], theme.colorScheme.primary);
    expect(colors[5], isNot(theme.colorScheme.primary));
    expect(colors[5], isNot(overspent));
    // Every period has a line: its income.
    expect(_painter(tester).lines.every((l) => l != null), isTrue);
  });

  testWidgets('AC4: tapping a bar shows its envelopes; a row opens the '
      'envelope on that period', (tester) async {
    await _pumpWithHistory(tester);
    await _openReports(tester);

    await _tapBar(tester, 'August');
    expect(_chart(tester).selected, 1);
    // 1,650 € in August: Groceries 445.60 € is 27 %, the car 9 %.
    expect(find.text('€445.60 · 27 %'), findsOneWidget);
    expect(find.text('€164.40 · 9 %'), findsOneWidget);
    expect(find.text('of €400.00'), findsOneWidget);

    await tapVisible(tester, find.text('€445.60 · 27 %'));
    expect(find.byType(EnvelopeScreen), findsOneWidget);
    expect(find.text('August'), findsOneWidget);
    expect(findAmount('€445.60 spent of €400.00'), findsOneWidget);
  });

  testWidgets('AC5: AVERAGES, Outings first with +€25.00', (tester) async {
    await _pumpWithHistory(tester);
    await _openReports(tester);

    await tester.scrollUntilVisible(find.text('+€25.00'), 200);
    await tester.pumpAndSettle();
    expect(find.text('+€25.00'), findsOneWidget);
    expect(find.text('€405.20 on average · €420.00 allocated'), findsOneWidget);
    expect(find.text('€175.00 on average · €150.00 allocated'), findsOneWidget);
    // Outings first, Groceries after Rent.
    final names = tester
        .widgetList<Text>(
          find.descendant(
            of: find.ancestor(
              of: find.text('€175.00 on average · €150.00 allocated'),
              matching: find.byType(Card),
            ),
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.data)
        .where((t) => ['Rent', 'Groceries', 'Outings', 'Car'].contains(t))
        .toList();
    expect(names, ['Outings', 'Rent', 'Groceries', 'Car']);
    final outings = tester.widget<Text>(find.text('+€25.00'));
    final context = tester.element(find.byType(ReportsScreen));
    expect(
      outings.style?.color,
      Theme.of(context).extension<BudgetColors>()!.overspent,
    );
  });

  testWidgets('AC6: with only the current period, the text of R8 and BY '
      'ENVELOPE', (tester) async {
    await pumpApp(
      tester,
      plan: _plan(),
      locale: 'en',
      seed: (repository) async {
        final snapshot = (await repository.loadSnapshot())!;
        await repository.addTransaction(
          date: d('2026-12-03'),
          amount: eur(850),
          envelopeId: snapshot.data.envelopes
              .firstWhere((e) => e.name == 'Rent')
              .id,
        );
      },
    );
    await _openReports(tester);

    expect(find.text('Reports fill in as your periods go by.'), findsOneWidget);
    expect(find.byType(PeriodBarChart), findsNothing);
    expect(find.text('€850.00 · 100 %'), findsOneWidget);
    expect(find.text('AVERAGES'), findsNothing);
  });

  testWidgets('R3: the choice of 12 periods is kept on the device', (
    tester,
  ) async {
    final app = await _pumpWithHistory(tester);
    await _openReports(tester);
    await tester.tap(find.text('12 periods'));
    await settle(tester);
    expect(app.preferences.getInt('reports.periods'), 12);
    // The budget started in July: still six periods.
    expect(_chart(tester).bars, hasLength(6));

    await restartApp(tester, app);
    await _openReports(tester);
    final capsule = tester.widget<SegmentedButton<int>>(
      find.byType(SegmentedButton<int>),
    );
    expect(capsule.selected, {12});
  });

  testWidgets('AC7: an envelope shows its last 6 periods against its '
      'allocation; tapping a bar changes the period', (tester) async {
    await _pumpWithHistory(tester);
    await _openGroceries(tester);

    expect(find.text('LAST 6 PERIODS'), findsOneWidget);
    final chart = _chart(tester);
    expect(
      [for (final b in chart.bars) b.value],
      [
        eur(380.20),
        eur(445.60),
        eur(412.10),
        eur(398.00),
        eur(390.10),
        eur(278.40),
      ],
    );
    expect(
      [for (final b in chart.bars) b.line],
      [eur(400), eur(400), eur(400), eur(400), eur(420), eur(420)],
    );
    expect(chart.selected, 5);
    // The chart is between the main tile and RECURRING, above THIS PERIOD.
    expect(
      tester.getTopLeft(find.text('LAST 6 PERIODS')).dy,
      lessThan(tester.getTopLeft(find.text('THIS PERIOD')).dy),
    );

    await _tapBar(tester, 'November');
    expect(find.text('November'), findsOneWidget);
    expect(findAmount('€390.10 spent of €420.00'), findsOneWidget);
    expect(_chart(tester).selected, 4);
  });

  testWidgets('R9: no chart for an envelope with only the current period', (
    tester,
  ) async {
    await pumpApp(tester, plan: _plan(), locale: 'en');
    await _openGroceries(tester);
    expect(find.byType(EnvelopeScreen), findsOneWidget);
    expect(find.text('LAST 6 PERIODS'), findsNothing);
  });

  testWidgets('AC8: screen reader labels of the chart and of each bar', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pumpWithHistory(tester);
    await _openReports(tester);

    expect(
      find.bySemanticsLabel(
        RegExp(
          r'^Spent per period\. July, €1,380\.00 spent of €2,400\.00 '
          r'income\. August, €1,650\.00 spent of €2,400\.00 income\. ',
        ),
      ),
      findsOneWidget,
    );
    final december = tester.getSemantics(
      find.bySemanticsLabel(
        'December, €1,210.00 spent so far of €2,400.00 income',
      ),
    );
    expect(december.flagsCollection.isButton, isTrue);
    expect(december.flagsCollection.isSelected, isNot(false));

    await tapVisible(tester, find.byTooltip('Back'));
    await _openGroceries(tester);
    expect(
      find.bySemanticsLabel('November, €390.10 spent of €420.00'),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('AC9, R12: at 200 % text, every second label under the bars', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 2.625;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pumpWithHistory(tester);
    await _openReports(tester);
    expect(tester.takeException(), isNull);

    Finder label(String text) => find.descendant(
      of: find.byType(PeriodBarChart),
      matching: find.text(text),
    );
    // The last one, December, is always there.
    for (final shown in ['Aug', 'Oct', 'Dec']) {
      expect(label(shown), findsOneWidget);
    }
    for (final hidden in ['Jul', 'Sep', 'Nov']) {
      expect(label(hidden), findsNothing);
    }
    // The values stay readable in the rows.
    await tester.ensureVisible(find.text('€278.40 · 23 %'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
