import 'package:envelo_core/envelo_core.dart';
import 'package:test/test.dart';

const eur = Currency.eur;

Money euros(num value) => Money((value * 100).round(), eur);

ImportLine line(
  String date,
  num amount,
  String label, {
  String? merchant,
  String? category,
  String? parent,
  String? type,
}) => ImportLine(
  date: CalendarDate.parse(date),
  amount: euros(amount),
  label: label,
  merchant: merchant,
  category: category,
  parentCategory: parent,
  bankType: type,
);

/// The envelopes of the quick start's templates (spec 0003, R4), by icon.
final templates = [
  for (final (i, icon) in [
    'home',
    'groceries',
    'transport',
    'outings',
    'energy',
    'internet',
    'subscriptions',
    'health',
    'savings',
  ].indexed)
    Envelope(id: icon, name: icon, icon: icon, sortOrder: i),
  const Envelope(id: 'misc', name: 'Misc', icon: 'misc', isDefault: true),
];

void main() {
  group('payee (R10 to R12)', () {
    test('the examples of R10', () {
      expect(
        payeeOf('CRV*CARREFOUR MARKET PARIS 02/11 CARTE X482'),
        'Carrefour Market Paris',
      );
      expect(
        payeeOf('PHARMACIE DU MARCHE LYON 18/11 CARTE X482'),
        'Pharmacie Du Marche Lyon',
      );
      expect(
        payeeOf('CARTE 02/11/26 CARREFOUR MARKET CB*4821'),
        'Carrefour Market',
      );
      expect(
        payeeOf('PRLV SEPA NETFLIX.COM ECH/051126 ID EMETTEUR/FR12ZZZ'),
        'Netflix.com',
      );
      expect(payeeOf('VIR ACME SAS SALAIRE NOVEMBRE'), 'Acme SAS Salaire');
      expect(payeeOf('E.LECLERC PARIS 16/11 CARTE X482'), 'E.Leclerc Paris');
    });

    test("the bank's merchant name is the payee (R11)", () {
      expect(
        payeeOf('CARTE 03/10/26 MONOPRIX CB*5678', merchant: 'Monoprix'),
        'Monoprix',
      );
    });

    test('the key drops what changes and keeps what matches (R12)', () {
      expect(
        payeeKeyOf('CRV*CARREFOUR MARKET PARIS 02/11 CARTE X482'),
        'CARREFOUR MARKET PARIS',
      );
      expect(
        payeeKeyOf('PRLV SEPA NETFLIX.COM ECH/051126 ID EMETTEUR/FR12ZZZ'),
        'NETFLIX COM',
      );
      // Two months of one salary give one key.
      expect(
        payeeKeyOf('VIR ACME SAS SALAIRE OCTOBRE'),
        payeeKeyOf('VIR ACME SAS SALAIRE NOVEMBRE'),
      );
      expect(
        payeeKeyOf('PHARMACIE DES LILAS LYON 17/09'),
        'PHARMACIE DES LILAS LYON',
      );
    });

    test('a label cut at 32 characters gives the same key (R12)', () {
      const full =
          'PRLV SEPA FONCIA GESTION LOCATIVE ECH/010926 ID EMETTEUR/FR45ZZZ1';
      expect(payeeKeyOf(full.substring(0, 32)), payeeKeyOf(full));
      // A day in the label does not change the key either.
      expect(
        payeeKeyOf('BRASSERIE DU THEATRE LYON 11/10 CARTE X1234'),
        payeeKeyOf('BRASSERIE DU THEATRE LYON 28/11 CARTE X1234'),
      );
    });
  });

  group('kinds (R13, R14)', () {
    ImportLineKind kindOf(ImportLine l, [List<ImportLine> others = const []]) =>
        analyzeImportLines([l, ...others], envelopes: templates).first.kind;

    test('salaries, by their words or by repetition', () {
      expect(
        kindOf(line('2026-11-26', 2410, 'VIR ACME SAS SALAIRE')),
        ImportLineKind.salary,
      );
      expect(
        kindOf(line('2026-11-05', 980, 'VIR FRANCE TRAVAIL')),
        ImportLineKind.salary,
      );
      final october = line('2026-10-27', 1800, 'VIR GLOBEX');
      final november = line('2026-11-26', 1850, 'VIR GLOBEX');
      expect(kindOf(november, [october]), ImportLineKind.salary);
      // Under 500 €, or too far apart: refunds.
      expect(
        kindOf(line('2026-11-26', 300, 'VIR TONTON'), [
          line('2026-10-27', 300, 'VIR TONTON'),
        ]),
        ImportLineKind.refund,
      );
      expect(
        kindOf(november, [line('2026-09-01', 1850, 'VIR GLOBEX')]),
        ImportLineKind.refund,
      );
    });

    test('withdrawals, card totals and own transfers', () {
      expect(
        kindOf(
          line(
            '2026-11-14',
            -60,
            'RETRAIT DAB 1411 PARIS 11 ATM PLUS CARTE X482',
          ),
        ),
        ImportLineKind.withdrawal,
      );
      expect(
        kindOf(line('2026-11-14', -40, 'DAB PARIS', type: 'ATM')),
        ImportLineKind.withdrawal,
      );
      expect(
        kindOf(line('2026-11-30', -612.4, 'FACTURE CARTE DU 301126')),
        ImportLineKind.cardTotal,
      );
      expect(
        kindOf(
          line('2026-11-28', -300, 'VIREMENT INTERNE VERS CPT 00012345601'),
        ),
        ImportLineKind.ownTransfer,
      );
      expect(
        kindOf(line('2026-10-02', -100, 'VIR INTERNE VERS CPT LIVRET A')),
        ImportLineKind.ownTransfer,
      );
    });

    test('loans and fees are expenses; PRET alone is not a loan', () {
      expect(
        kindOf(line('2026-11-05', -420, 'ECH PRET 0012345')),
        ImportLineKind.expense,
      );
      expect(
        kindOf(line('2026-11-30', -9.5, 'F COTIS EUROCOMPTE')),
        ImportLineKind.expense,
      );
      expect(
        kindOf(line('2026-11-13', -31.5, 'PRET A MANGER LYON')),
        ImportLineKind.expense,
      );
      expect(
        kindOf(line('2026-11-24', 23, 'VIR CPAM PARIS REMBT SOINS')),
        ImportLineKind.refund,
      );
    });

    test('ignored lines start unticked and can be ticked back', () {
      final entries = analyzeImportLines([
        line('2026-11-28', -300, 'VIREMENT INTERNE VERS CPT 00012345601'),
      ], envelopes: templates);
      var review = ImportReview(entries);
      expect(review.ignored, [0]);
      expect(review.toCheck, isEmpty);
      review = review.setIgnored(0, ignored: false);
      expect(review.ignored, isEmpty);
      expect(review.toCheck, [0]);
    });

    test('a card total with no card payment that month gives the hint', () {
      final entries = analyzeImportLines([
        line('2026-11-30', -612.4, 'FACTURE CARTE DU 301126'),
        line('2026-11-05', -13.49, 'PRLV SEPA NETFLIX.COM'),
      ], envelopes: templates);
      expect(deferredCardHint(entries, eur), euros(612.4));
      final withCard = analyzeImportLines([
        line('2026-11-30', -612.4, 'FACTURE CARTE DU 301126'),
        line('2026-11-03', -87.35, 'CARREFOUR MARKET PARIS 02/11 CARTE X482'),
      ], envelopes: templates);
      expect(deferredCardHint(withCard, eur), isNull);
    });
  });

  group('placement (R15, R17 to R20)', () {
    ImportEntry placed(
      ImportLine l, {
      List<Envelope>? envelopes,
      List<PayeeRule> rules = const [],
    }) => analyzeImportLines(
      [l],
      envelopes: envelopes ?? templates,
      rules: rules,
    ).single;

    test('keywords point to template envelopes by icon', () {
      final renamed = [
        for (final e in templates)
          Envelope(
            id: 'id-${e.icon}',
            name: 'Food',
            icon: e.icon,
            sortOrder: e.sortOrder,
          ),
      ];
      final entry = placed(
        line(
          '2026-11-03',
          -87.35,
          'CRV*CARREFOUR MARKET PARIS 02/11 CARTE X482',
        ),
        envelopes: renamed,
      );
      expect(entry.envelopeId, 'id-groceries');
      expect(entry.source, PlacementSource.keyword);
      expect(entry.guess, isFalse);
    });

    test(
      'guess keywords, and keywords of two envelopes, are guesses (R18)',
      () {
        final leclerc = placed(
          line('2026-11-17', -112.8, 'E.LECLERC PARIS 16/11 CARTE X482'),
        );
        expect(leclerc.envelopeId, 'groceries');
        expect(leclerc.guess, isTrue);
        final livret = placed(
          line('2026-11-27', -200, 'VIR INST VERS LIVRET A'),
        );
        expect(livret.envelopeId, 'savings');
        expect(livret.guess, isTrue);
        // UBER (Transport) and UBER EATS (Outings): the first row wins.
        final eats = placed(line('2026-11-20', -24, 'UBER EATS PARIS'));
        expect(eats.envelopeId, 'transport');
        expect(eats.guess, isTrue);
      },
    );

    test("the bank's category, then its parent, as a guess", () {
      final engie = placed(
        line(
          '2026-11-08',
          -71.2,
          'PRLV SEPA MON FOURNISSEUR',
          category: 'Energie (électricité, gaz, fuel, chauffage…)',
          parent: 'Logement',
        ),
      );
      expect(engie.envelopeId, 'energy');
      expect(engie.source, PlacementSource.bankCategory);
      expect(engie.guess, isTrue);
      final unknown = placed(
        line(
          '2026-10-19',
          -18.75,
          'CARTE 18/10/26 LIBRAIRIE DES ARTS CB*5678',
          category: 'Non catégorisé',
          parent: 'Non catégorisé',
        ),
      );
      expect(unknown.isToCheck, isTrue);
    });

    test('a payee rule comes first, the longest one', () {
      final entry = placed(
        line('2026-11-21', -38, 'LA TABLE DE ZOE PARIS 20/11 CARTE X482'),
        rules: const [
          PayeeRule(payeeKey: 'LA TABLE', envelopeId: 'misc'),
          PayeeRule(payeeKey: 'LA TABLE DE ZOE', envelopeId: 'outings'),
        ],
      );
      expect(entry.envelopeId, 'outings');
      expect(entry.source, PlacementSource.rule);
      expect(entry.guess, isFalse);
    });

    test(
      'archived envelopes: keywords skip them, rules make lines to check',
      () {
        final archived = [
          for (final e in templates)
            e.icon == 'groceries'
                ? Envelope(
                    id: e.id,
                    name: e.name,
                    icon: e.icon,
                    archivedOn: CalendarDate(2026, 10, 1),
                  )
                : e,
        ];
        final lidl = line(
          '2026-11-19',
          -44.25,
          'CRV*LIDL LYON 7E 18/11 CARTE X1234',
        );
        expect(placed(lidl, envelopes: archived).isToCheck, isTrue);
        expect(
          placed(
            lidl,
            envelopes: archived,
            rules: const [PayeeRule(payeeKey: 'LIDL', envelopeId: 'groceries')],
          ).isToCheck,
          isTrue,
        );
      },
    );

    test('withdrawals go to the cash envelope, or to a new one (R15)', () {
      final withdrawal = line('2026-11-14', -60, 'RETRAIT DAB 1411 PARIS');
      expect(placed(withdrawal).envelopeId, newWithdrawalsEnvelopeId);
      final withCash = [
        ...templates,
        const Envelope(id: 'cash-id', name: 'Retraits', icon: withdrawalsIcon),
      ];
      expect(placed(withdrawal, envelopes: withCash).envelopeId, 'cash-id');
    });
  });

  group('amounts (R21, R22)', () {
    final rule = PeriodRule.firstOfMonth;

    test('rounded up to a multiple of 10', () {
      expect(roundUpToTen(20015, 1, eur), euros(210));
      expect(roundUpToTen(78000, 1, eur), euros(780));
      expect(roundUpToTen(1, 1, eur), euros(10));
      expect(roundUpToTen(0, 1, eur), isNull);
      expect(roundUpToTen(-500, 1, eur), isNull);
    });

    test('covered periods, give or take 3 days', () {
      final november = ImportRange(
        CalendarDate(2026, 11, 2),
        CalendarDate(2026, 11, 28),
      );
      expect(november.coveredPeriods(rule), hasLength(1));
      final crossing = ImportRange(
        CalendarDate(2026, 9, 29),
        CalendarDate(2026, 10, 28),
      );
      expect(
        crossing.coveredPeriods(rule).single.start,
        CalendarDate(2026, 10, 1),
      );
      final threeWeeks = ImportRange(
        CalendarDate(2026, 11, 2),
        CalendarDate(2026, 11, 22),
      );
      expect(threeWeeks.coveredPeriods(rule), isEmpty);
      // A period from the 25th and a file from the 1st to the 30th.
      final november25 = ImportRange(
        CalendarDate(2026, 11, 1),
        CalendarDate(2026, 11, 30),
      );
      expect(november25.coveredPeriods(PeriodRule(25)), isEmpty);
    });

    test('estimated from the days of the range when no period is covered', () {
      final entries = analyzeImportLines([
        line('2026-11-02', -50, 'LIDL PARIS'),
        line('2026-11-22', -55, 'LIDL PARIS'),
      ], envelopes: templates);
      final current = rule.periodContaining(CalendarDate(2026, 12, 11));
      final proposal = envelopeProposals(
        entries,
        range: ImportRange(
          CalendarDate(2026, 11, 2),
          CalendarDate(2026, 11, 22),
        ),
        rule: rule,
        current: current,
        currency: eur,
      ).single;
      // 105 € × 31 days ÷ 21 days = 155 €, rounded up to 160 €.
      expect(proposal.basis.estimatedFromDays, 21);
      expect(proposal.proposed, euros(160));
    });

    test('refunds larger than the spending propose nothing', () {
      final entries = analyzeImportLines([
        line('2026-11-19', -10, 'PHARMACIE DU MARCHE PARIS'),
        line('2026-11-24', 23, 'VIR CPAM PARIS REMBT SOINS'),
      ], envelopes: templates);
      final proposal = envelopeProposals(
        entries,
        range: ImportRange(
          CalendarDate(2026, 11, 1),
          CalendarDate(2026, 11, 30),
        ),
        rule: rule,
        current: rule.periodContaining(CalendarDate(2026, 12, 11)),
        currency: eur,
      ).single;
      expect(proposal.basis.total, euros(-13));
      expect(proposal.proposed, isNull);
      expect(proposal.ticked, isFalse);
    });
  });

  test('the quick start example, Crédit Mutuel, one month', () {
    final lines = [
      line('2026-11-02', -780, 'PRLV SEPA FONCIA GESTION LOYER NOV'),
      line('2026-11-03', -87.35, 'CRV*CARREFOUR MARKET PARIS 02/11 CARTE X482'),
      line('2026-11-05', -13.49, 'PRLV SEPA NETFLIX.COM ECH/051126'),
      line('2026-11-06', -64.2, 'PRLV SEPA EDF CLIENTS PARTICULIERS'),
      line('2026-11-08', -55.1, 'TOTAL ACCESS PARIS 07/11 CARTE X482'),
      line('2026-11-12', -19.99, 'PRLV SEPA FREE MOBILE'),
      line('2026-11-14', -60, 'RETRAIT DAB 1411 PARIS 11 ATM PLUS CARTE X482'),
      line('2026-11-17', -112.8, 'E.LECLERC PARIS 16/11 CARTE X482'),
      line('2026-11-19', -31.6, 'PHARMACIE DU MARCHE PARIS 18/11 CARTE X482'),
      line('2026-11-21', -38, 'LA TABLE DE ZOE PARIS 20/11 CARTE X482'),
      line('2026-11-24', 23, 'VIR CPAM PARIS REMBT SOINS'),
      line('2026-11-26', 2410, 'VIR ACME SAS SALAIRE NOVEMBRE'),
      line('2026-11-27', -200, 'VIR INST VERS LIVRET A'),
      line('2026-11-28', -300, 'VIREMENT INTERNE VERS CPT 00012345601'),
    ];
    final rule = PeriodRule.firstOfMonth;
    final today = CalendarDate(2026, 12, 1);
    final current = rule.periodContaining(today);
    final range = ImportRange.of(lines.map((l) => l.date))!;
    expect(range.coveredPeriods(rule), hasLength(1));

    var review = ImportReview(analyzeImportLines(lines, envelopes: templates));
    String payeeAt(int i) => review.entries[i].payee;
    expect(review.guesses.map(payeeAt), ['E.Leclerc Paris', 'Vers Livret A']);
    expect(review.toCheck.map(payeeAt), ['La Table De Zoe Paris']);
    expect(review.ignored.map(payeeAt), ['Interne Vers Cpt']);

    Map<String, String?> amounts() => {
      for (final p in envelopeProposals(
        review.entries,
        range: range,
        rule: rule,
        current: current,
        currency: eur,
      ))
        p.envelopeId: p.proposed?.toDecimalString(),
    };
    expect(amounts(), {
      'home': '780.00',
      'groceries': '210.00',
      'subscriptions': '20.00',
      'energy': '70.00',
      'transport': '60.00',
      'internet': '20.00',
      newWithdrawalsEnvelopeId: '60.00',
      'health': '10.00',
      'savings': '200.00',
    });

    // La Table De Zoe moved to Outings, "Always for" on; both guesses
    // confirmed.
    review = review.move(review.toCheck.single, 'outings').confirmAllGuesses();
    expect(review.guesses, isEmpty);
    expect(review.toCheck, isEmpty);
    expect(amounts()['outings'], '40.00');
    expect(
      review.newRules.keys,
      unorderedEquals([
        payeeKeyOf('LA TABLE DE ZOE PARIS 20/11 CARTE X482'),
        payeeKeyOf('E.LECLERC PARIS 16/11 CARTE X482'),
        payeeKeyOf('VIR INST VERS LIVRET A'),
      ]),
    );

    final salaries = findSalaries(
      review.entries,
      range: range,
      rule: rule,
      current: current,
      currency: eur,
    );
    expect(salaries.single.amount, euros(2410));
    expect(salaries.single.payDay, 26);
    expect(salaries.single.payee, 'Acme SAS Salaire');

    final recurring = recurringProposals(
      findRecurring(review.entries),
      rules: const [],
      today: today,
    );
    expect(
      [
        for (final p in recurring.cast<NewRecurringProposal>())
          '${p.candidate.payee} ${p.candidate.amount.toDecimalString()} '
              '${p.startDate} ${p.ticked}',
      ],
      [
        'Foncia Gestion Loyer Nov 780.00 2026-12-02 false',
        'Netflix.com 13.49 2026-12-05 false',
        'EDF Clients Particuliers 64.20 2026-12-06 false',
        'Free Mobile 19.99 2026-12-12 false',
      ],
    );
  });

  test('the existing budget example, BoursoBank, three months', () {
    final lines = <ImportLine>[
      for (final (month, groceries) in [
        (9, 380.2),
        (10, 445.6),
        (11, 412.1),
      ]) ...[
        line(
          '2026-${month.toString().padLeft(2, '0')}-03',
          -groceries,
          'CARTE ${month.toString().padLeft(2, '0')}/26 CARREFOUR MARKET CB*4821',
          merchant: 'Carrefour Market',
          category: 'Alimentation',
          parent: 'Vie quotidienne',
        ),
        line(
          '2026-${month.toString().padLeft(2, '0')}-05',
          month == 11 ? -15.99 : -13.49,
          'PRLV SEPA NETFLIX.COM',
          merchant: 'Netflix',
        ),
        line(
          '2026-${month.toString().padLeft(2, '0')}-09',
          -11.12,
          'CARTE ${month.toString().padLeft(2, '0')}/26 SPOTIFY CB*4821',
          merchant: 'Spotify',
        ),
        line(
          '2026-${month.toString().padLeft(2, '0')}-26',
          2410,
          'VIR SEPA ACME SAS SALAIRE',
          merchant: 'Acme Sas',
        ),
      ],
    ];
    final rule = PeriodRule.firstOfMonth;
    final today = CalendarDate(2026, 12, 1);
    final current = rule.periodContaining(today);
    final range = ImportRange(
      CalendarDate(2026, 9, 1),
      CalendarDate(2026, 11, 30),
    );
    expect(range.coveredPeriods(rule), hasLength(3));

    final entries = analyzeImportLines(lines, envelopes: templates);
    final groceries = envelopeProposals(
      entries,
      range: range,
      rule: rule,
      current: current,
      currency: eur,
      currentAllocations: {'groceries': euros(400)},
    ).firstWhere((p) => p.envelopeId == 'groceries');
    expect(groceries.basis.total, euros(1237.9));
    expect(groceries.basis.periods, 3);
    expect(groceries.proposed, euros(420));
    expect(groceries.current, euros(400));
    expect(groceries.ticked, isTrue);
    expect(groceries.basis.entries.first.line.date, CalendarDate(2026, 11, 3));

    final netflixRule = RecurringRule(
      id: 'netflix',
      name: 'Netflix',
      envelopeId: 'subscriptions',
      frequency: RecurrenceFrequency.monthly,
      dayOfMonth: 5,
      startDate: CalendarDate(2026, 1, 5),
      prices: [Effective(CalendarDate(2026, 1, 5), euros(13.49))],
    );
    final recurring = recurringProposals(
      findRecurring(entries),
      rules: [netflixRule],
      today: today,
    );
    final price = recurring.whereType<NewPriceProposal>().single;
    expect(price.rule.id, 'netflix');
    expect(price.oldPrice, euros(13.49));
    expect(price.newPrice, euros(15.99));
    expect(price.from, CalendarDate(2026, 12, 5));
    expect(price.ticked, isTrue);
    final spotify = recurring.whereType<NewRecurringProposal>().single;
    expect(spotify.candidate.payee, 'Spotify');
    expect(spotify.candidate.monthly, isTrue);
    expect(spotify.ticked, isTrue);
    expect(spotify.startDate, CalendarDate(2026, 12, 9));

    const salary = Income(id: 'salary', label: 'Salary', payDay: 26);
    final incomes = incomeProposals(
      findSalaries(
        entries,
        range: range,
        rule: rule,
        current: current,
        currency: eur,
      ),
      incomes: [salary],
      amounts: [
        IncomeAmount(
          incomeId: 'salary',
          from: CalendarDate(2026, 1, 1),
          amount: euros(2350),
        ),
      ],
      current: current,
    );
    final change = incomes.single as IncomeAmountProposal;
    expect(change.income.id, 'salary');
    expect(change.oldAmount, euros(2350));
    expect(change.newAmount, euros(2410));
  });

  group('recurring (R25 to R27)', () {
    test('lines every month at different amounts are not recurring', () {
      final entries = analyzeImportLines([
        line('2026-09-03', -54.2, 'CARREFOUR MARKET LYON'),
        line('2026-10-03', -98.1, 'CARREFOUR MARKET LYON'),
        line('2026-11-03', -61.35, 'CARREFOUR MARKET LYON'),
      ], envelopes: templates);
      expect(findRecurring(entries), isEmpty);
    });

    test('a matching operation with the same price proposes nothing', () {
      final entries = analyzeImportLines([
        line('2026-10-14', -19.99, 'PRLV SEPA FREE MOBILE'),
        line('2026-11-16', -19.99, 'PRLV SEPA FREE MOBILE'),
      ], envelopes: templates);
      final rule = RecurringRule(
        id: 'free',
        name: 'Phone',
        envelopeId: 'internet',
        frequency: RecurrenceFrequency.monthly,
        dayOfMonth: 14,
        startDate: CalendarDate(2026, 1, 14),
        prices: [Effective(CalendarDate(2026, 1, 14), euros(19.99))],
      );
      expect(
        recurringProposals(
          findRecurring(entries),
          rules: [rule],
          today: CalendarDate(2026, 12, 1),
        ),
        isEmpty,
      );
    });

    test('an operation with the payee key matches whatever its price', () {
      final entries = analyzeImportLines([
        line('2026-11-08', -71.2, 'PRLV SEPA ENGIE'),
      ], envelopes: templates);
      final rule = RecurringRule(
        id: 'engie',
        name: 'Gas',
        envelopeId: 'energy',
        frequency: RecurrenceFrequency.monthly,
        dayOfMonth: 20,
        startDate: CalendarDate(2026, 1, 20),
        prices: [Effective(CalendarDate(2026, 1, 20), euros(60))],
        payeeKey: 'ENGIE',
      );
      final proposal =
          recurringProposals(
                findRecurring(entries),
                rules: [rule],
                today: CalendarDate(2026, 12, 1),
              ).single
              as NewPriceProposal;
      expect(proposal.from, CalendarDate(2026, 12, 20));
    });

    test('salaries, withdrawals and ignored lines are never recurring', () {
      final entries = analyzeImportLines([
        for (final month in ['09', '10', '11']) ...[
          line('2026-$month-26', 2410, 'VIR ACME SAS SALAIRE'),
          line('2026-$month-10', -40, 'RETRAIT DAB LYON'),
          line('2026-$month-02', -100, 'VIR INTERNE VERS CPT LIVRET'),
        ],
      ], envelopes: templates);
      expect(findRecurring(entries), isEmpty);
    });
  });

  group('incomes (R28, R29)', () {
    final rule = PeriodRule.firstOfMonth;
    final current = rule.periodContaining(CalendarDate(2026, 12, 1));
    final range = ImportRange(
      CalendarDate(2026, 9, 1),
      CalendarDate(2026, 11, 30),
    );

    test('two salaries of one payee in a period are summed, not rounded', () {
      final entries = analyzeImportLines([
        line('2026-09-28', 2410, 'VIR ACME SAS SALAIRE'),
        line('2026-10-28', 2410, 'VIR ACME SAS SALAIRE'),
        line('2026-10-30', 500.05, 'VIR ACME SAS SALAIRE PRIME'),
        line('2026-11-27', 2410, 'VIR ACME SAS SALAIRE'),
      ], envelopes: templates);
      final salaries = findSalaries(
        entries,
        range: range,
        rule: rule,
        current: current,
        currency: eur,
      );
      // "SALAIRE PRIME" has its own key: two payees.
      expect(salaries, hasLength(2));
      final main = salaries.firstWhere((s) => s.payee == 'Acme SAS Salaire');
      expect(main.amount, euros(2410));
      final bonus = salaries.firstWhere((s) => s.payee != 'Acme SAS Salaire');
      expect(bonus.amount, euros(166.68));
    });

    test('a salary with no match proposes a new income', () {
      final entries = analyzeImportLines([
        line('2026-11-27', 2410, 'VIR ACME SAS SALAIRE'),
      ], envelopes: templates);
      final proposals = incomeProposals(
        findSalaries(
          entries,
          range: range,
          rule: rule,
          current: current,
          currency: eur,
        ),
        incomes: const [Income(id: 'other', label: 'Other', payDay: 5)],
        amounts: [
          IncomeAmount(
            incomeId: 'other',
            from: CalendarDate(2026, 1, 1),
            amount: euros(900),
          ),
        ],
        current: current,
      );
      expect(proposals.single, isA<NewIncomeProposal>());
      expect(proposals.single.salary.payDay, 27);
    });
  });

  group('review (R19, R23, R32)', () {
    final lines = [
      line('2026-11-21', -38, 'LA TABLE DE ZOE PARIS 20/11 CARTE X482'),
      line('2026-11-28', -42, 'LA TABLE DE ZOE PARIS 27/11 CARTE X482'),
      line('2026-11-25', -480, 'MAAF ASSURANCES'),
    ];

    test('moving one line moves its payee and saves a rule, unless off', () {
      final review = ImportReview(
        analyzeImportLines(lines, envelopes: templates),
      );
      final always = review.move(0, 'outings');
      expect(always.entries[1].envelopeId, 'outings');
      expect(always.newRules, {payeeKeyOf(lines[0].label): 'outings'});
      final once = review.move(0, 'outings', always: false);
      expect(once.entries[1].envelopeId, isNull);
      expect(once.newRules, isEmpty);
    });

    test('left out lines do not count and are not to check', () {
      var review = ImportReview(
        analyzeImportLines(lines, envelopes: templates),
      );
      review = review.leaveOut(2);
      expect(review.toCheck, [0, 1]);
      review = review.putToCheckIn('misc');
      expect(review.toCheck, isEmpty);
      expect(review.entries[0].source, PlacementSource.misc);
      expect(review.newRules, isEmpty);
      expect(review.entries[2].counts, isFalse);
    });
  });
}
