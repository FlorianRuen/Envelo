// Spec 0017: every envelope can be chosen in the import, envelopes used in
// a period, recurring payees out of To check. Every label, amount and
// reference is invented (ADR 0009).
import 'package:envelo_core/envelo_core.dart';
import 'package:test/test.dart';

const eur = Currency.eur;

Money euros(num value) => Money((value * 100).round(), eur);
CalendarDate d(String iso) => CalendarDate.parse(iso);

ImportLine line(String date, num amount, String label) =>
    ImportLine(date: d(date), amount: euros(amount), label: label);

/// The twelve envelopes of the quick start (spec 0016, R35), then Misc.
final quickStart = [
  for (final (i, icon) in [
    'home',
    'groceries',
    'transport',
    'outings',
    'energy',
    'internet',
    'subscriptions',
    'health',
    'insurance',
    'taxes',
    'gifts',
    'savings',
  ].indexed)
    Envelope(id: icon, name: icon, icon: icon, sortOrder: i),
  const Envelope(
    id: 'misc',
    name: 'Misc',
    icon: 'misc',
    isDefault: true,
    sortOrder: 12,
  ),
];

/// Sam's budget (spec 0017, second example).
final sam = [
  for (final (i, (id, icon)) in [
    ('rent', 'home'),
    ('groceries', 'groceries'),
    ('transport', 'transport'),
    ('energy', 'energy'),
    ('internet', 'internet'),
    ('subs', 'subscriptions'),
    ('health', 'health'),
  ].indexed)
    Envelope(id: id, name: id, icon: icon, sortOrder: i),
  const Envelope(
    id: 'misc',
    name: 'Misc',
    icon: 'misc',
    isDefault: true,
    sortOrder: 7,
  ),
];

RecurringRule monthly(
  String id,
  num price,
  int day,
  String envelope, {
  String? payeeKey,
}) => RecurringRule(
  id: id,
  name: id,
  envelopeId: envelope,
  frequency: RecurrenceFrequency.monthly,
  dayOfMonth: day,
  startDate: d('2026-01-01'),
  prices: [Effective(d('2026-01-01'), euros(price))],
  payeeKey: payeeKey,
);

final rule = PeriodRule.firstOfMonth;
final december = rule.periodContaining(d('2026-12-12'));

List<EnvelopeProposal> proposalsOf(
  ImportReview review,
  ImportRange range, {
  Map<String, Money> allocations = const {},
  Iterable<String?> recurringEnvelopeIds = const [],
}) => envelopeProposals(
  review.entries,
  range: range,
  rule: rule,
  current: december,
  currency: eur,
  currentAllocations: allocations,
  recurringEnvelopeIds: recurringEnvelopeIds,
);

Money? proposedFor(List<EnvelopeProposal> proposals, String id) =>
    proposals.where((p) => p.envelopeId == id).firstOrNull?.proposed;

void main() {
  group('used in a period (R16, AC14)', () {
    Transaction expense(String id, String date, num amount, String envelope) =>
        Transaction(
          id: id,
          date: d(date),
          amount: euros(amount),
          envelopeId: envelope,
        );

    BudgetData budget({
      List<Transaction> transactions = const [],
      List<RecurringRule> rules = const [],
      List<Allocation> allocations = const [],
    }) => BudgetData(
      currency: eur,
      periodRule: rule,
      envelopes: [
        const Envelope(id: 'rent', name: 'Rent', sortOrder: 0),
        const Envelope(id: 'gifts', name: 'Gifts', sortOrder: 1),
        const Envelope(id: 'insurance', name: 'Insurance', sortOrder: 2),
        Envelope(
          id: 'old',
          name: 'Old',
          sortOrder: 3,
          archivedOn: d('2026-10-15'),
        ),
        const Envelope(id: 'misc', name: 'Misc', sortOrder: 4, isDefault: true),
      ],
      allocations: [
        Allocation(
          envelopeId: 'rent',
          from: d('2026-01-01'),
          amount: euros(800),
        ),
        Allocation(
          envelopeId: 'gifts',
          from: d('2026-01-01'),
          amount: euros(0),
        ),
        ...allocations,
      ],
      transactions: transactions,
      recurringRules: rules,
    );

    List<String> used(BudgetData data, BudgetPeriod period) => [
      for (final e in BudgetEngine.summarize(
        data,
        period,
        today: d('2026-12-12'),
      ).usedEnvelopes)
        e.envelope.id,
    ];

    List<String> unused(BudgetData data, BudgetPeriod period) => [
      for (final e in BudgetEngine.summarize(
        data,
        period,
        today: d('2026-12-12'),
      ).unusedEnvelopes)
        e.envelope.id,
    ];

    final january = rule.periodContaining(d('2027-01-10'));
    final october = rule.periodContaining(d('2026-10-10'));

    test('an amount above 0 makes it used; Misc always is, even at 0', () {
      final data = budget();
      expect(used(data, december), ['rent', 'misc']);
      expect(unused(data, december), ['gifts', 'insurance']);
    });

    test('Gifts at 0: used in December from a 45 € gift on 14 December, '
        'not in January', () {
      final data = budget(
        transactions: [expense('gift', '2026-12-14', 45, 'gifts')],
      );
      expect(used(data, december), ['rent', 'gifts', 'misc']);
      expect(used(data, january), ['rent', 'misc']);
      final summary = BudgetEngine.summarize(
        data,
        december,
        today: d('2026-12-14'),
      );
      final gifts = summary.envelopes.firstWhere(
        (e) => e.envelope.id == 'gifts',
      );
      expect(gifts.available, euros(-45));
    });

    test('a refund only makes it used, even when it adds up to nothing', () {
      final data = budget(
        transactions: [
          Transaction(
            id: 'back',
            date: d('2026-12-03'),
            amount: euros(12),
            envelopeId: 'gifts',
            kind: TransactionKind.refund,
          ),
          expense('a', '2026-12-04', 10, 'insurance'),
          Transaction(
            id: 'b',
            date: d('2026-12-05'),
            amount: euros(10),
            envelopeId: 'insurance',
            kind: TransactionKind.refund,
          ),
        ],
      );
      expect(used(data, december), ['rent', 'gifts', 'insurance', 'misc']);
    });

    test('Insurance at 0 with an Allianz of 42.60 € due on 6 December is '
        'used, over by 42.60 €; posted, it still is', () {
      final allianz = monthly('allianz', 42.6, 6, 'insurance');
      final data = budget(rules: [allianz]);
      final summary = BudgetEngine.summarize(
        data,
        december,
        today: d('2026-12-01'),
      );
      expect(used(data, december), ['rent', 'insurance', 'misc']);
      final insurance = summary.usedEnvelopes[1];
      expect(insurance.upcoming, euros(42.6));
      expect(insurance.available, euros(-42.6));
      expect(insurance.status, EnvelopeStatus.overspent);
      // Dismissed, the occurrence is no longer due: not used.
      final dismissed = BudgetData(
        currency: eur,
        periodRule: rule,
        envelopes: data.envelopes,
        allocations: data.allocations,
        recurringRules: [allianz],
        dismissedOccurrenceIds: {
          EnveloIds.occurrenceId('allianz', d('2026-12-06')),
        },
      );
      expect(used(dismissed, december), ['rent', 'misc']);
    });

    test('a past period is worked out on its own: an amount in October, '
        'at 0 now', () {
      final data = budget(
        allocations: [
          Allocation(
            envelopeId: 'insurance',
            from: d('2026-10-01'),
            amount: euros(50),
          ),
          Allocation(
            envelopeId: 'insurance',
            from: d('2026-11-01'),
            amount: euros(0),
          ),
        ],
      );
      expect(used(data, october), ['rent', 'insurance', 'misc']);
      expect(used(data, december), ['rent', 'misc']);
    });

    test('AC15: the totals are those of every envelope; archived ones are '
        'never under No amount (R20)', () {
      final data = budget(
        transactions: [expense('t', '2026-12-02', 30, 'rent')],
        rules: [monthly('allianz', 42.6, 6, 'insurance')],
      );
      final summary = BudgetEngine.summarize(
        data,
        december,
        today: d('2026-12-01'),
      );
      Money sum(Iterable<Money> values) => Money.sum(values, eur);
      expect(
        summary.allocated,
        sum(summary.usedEnvelopes.map((e) => e.allocated)),
      );
      expect(summary.spent, sum(summary.usedEnvelopes.map((e) => e.spent)));
      expect(
        summary.upcoming,
        sum(summary.usedEnvelopes.map((e) => e.upcoming)),
      );
      expect(unused(data, december), ['gifts']);
      // Archived on 15 October, Old is in October's envelopes, not under No
      // amount; Insurance has its Allianz due.
      expect(
        BudgetEngine.summarize(
          data,
          october,
          today: d('2026-12-01'),
        ).envelopes.map((e) => e.envelope.id),
        contains('old'),
      );
      expect(unused(data, october), ['gifts']);
    });
  });

  group('every envelope can be chosen (R1, R2)', () {
    test('AC1, AC3: the quick start example offers the used ones first, '
        'then the templates, then what the import can create', () {
      // Used: Rent, Insurance and Gifts have a line; Misc always.
      final choices = importEnvelopeChoices(
        quickStart,
        used: {'home', 'insurance', 'gifts', 'misc'}.contains,
      );
      expect(choices.used, ['home', 'insurance', 'gifts', 'misc']);
      expect(choices.notUsed, [
        'groceries',
        'transport',
        'outings',
        'energy',
        'internet',
        'subscriptions',
        'health',
        'taxes',
        'savings',
        newLoansEnvelopeId,
        newBankFeesEnvelopeId,
        newCarEnvelopeId,
        newHomeEnvelopeId,
        newClothingEnvelopeId,
        newChildrenEnvelopeId,
        newPetsEnvelopeId,
        newHolidaysEnvelopeId,
        newWithdrawalsEnvelopeId,
      ]);
    });

    test('AC2, AC3: the Settings example offers Sam\'s envelopes, Gifts, '
        'then the others the import can create', () {
      final choices = importEnvelopeChoices(
        sam,
        used: (id) => !isNewImportEnvelope(id) || id == newGiftsEnvelopeId,
      );
      expect(choices.used, [...sam.map((e) => e.id), newGiftsEnvelopeId]);
      expect(choices.notUsed, [
        newTaxesEnvelopeId,
        newLoansEnvelopeId,
        newInsuranceEnvelopeId,
        newBankFeesEnvelopeId,
        newCarEnvelopeId,
        newHomeEnvelopeId,
        newClothingEnvelopeId,
        newChildrenEnvelopeId,
        newPetsEnvelopeId,
        newHolidaysEnvelopeId,
        newWithdrawalsEnvelopeId,
      ]);
    });

    test('AC18: an archived envelope is not offered; an archived Car makes '
        'a new Car offered', () {
      final envelopes = [
        ...sam,
        Envelope(
          id: 'car',
          name: 'Car',
          icon: 'car',
          sortOrder: 9,
          archivedOn: d('2026-06-01'),
        ),
      ];
      final choices = importEnvelopeChoices(envelopes, used: (_) => true);
      expect(choices.used, isNot(contains('car')));
      expect(choices.used, contains(newCarEnvelopeId));
    });

    test('an envelope the import creates listed in step 3 is not repeated', () {
      final listed = [
        ...quickStart,
        const Envelope(id: newCarEnvelopeId, name: 'Car', icon: 'car'),
      ];
      expect(
        importEnvelopesMissingFrom(listed),
        isNot(contains(newCarEnvelopeId)),
      );
      final choices = importEnvelopeChoices(listed, used: (_) => false);
      expect(
        choices.notUsed.where((id) => id == newCarEnvelopeId),
        hasLength(1),
      );
    });
  });

  group('recurring payees leave To check (R9 to R15)', () {
    // The quick start example: November 2026, from the 1st.
    final novemberLines = [
      line('2026-11-02', -780, 'PRLV SEPA FONCIA GESTION LOYER NOV'),
      line('2026-11-03', -24.1, 'PRLV SEPA HABITAT PROTECT 0042'),
      line('2026-11-06', -42.6, 'PRLV SEPA ALLIANZ IARD ECH/061126'),
      line('2026-11-12', -186, 'GARAGE DUPONT 11/11 CARTE X482'),
      line('2026-11-20', -45, 'INTERFLORA 19/11 CARTE X482'),
      line('2026-11-27', 2410, 'VIR ACME SAS SALAIRE NOVEMBRE'),
    ];
    final novemberRange = ImportRange(d('2026-11-01'), d('2026-11-30'));
    ImportReview alex() => ImportReview.analyze(
      novemberLines,
      envelopes: quickStart,
      sizing: novemberRange.sizingPeriod(rule),
    );

    test('AC7, AC19: the quick start example; Habitat Protect is in Misc '
        'for now, counted in Misc, not to check', () {
      final review = alex();
      expect(review.entries.map((e) => e.envelopeId), [
        'home',
        'misc',
        'insurance',
        null,
        'gifts',
        null,
      ]);
      expect(review.entries[1].source, PlacementSource.miscForNow);
      expect(review.toCheckGroups.map((g) => '${g.payee} ${g.total}'), [
        'Garage Dupont ${euros(186)}',
      ]);
      final proposals = proposalsOf(review, novemberRange);
      expect(proposedFor(proposals, 'home'), euros(780));
      expect(proposedFor(proposals, 'insurance'), euros(50));
      expect(proposedFor(proposals, 'gifts'), euros(0));
      expect(proposedFor(proposals, 'misc'), euros(30));

      final recurring = findRecurring(review.entries);
      final habitat = recurring.firstWhere((c) => c.payee == 'Habitat Protect');
      expect(habitat.envelopeId, 'misc');
      expect(habitat.envelopeToChoose, isTrue);
      final allianz = recurring.firstWhere((c) => c.payee == 'Allianz Iard');
      expect(allianz.envelopeId, 'insurance');
      expect(allianz.envelopeToChoose, isFalse);
    });

    test('AC1, AC5: Garage Dupont chosen in Car makes Car used at 190 €', () {
      var review = alex();
      final garage = review.toCheck.single;
      review = review.move(garage, newCarEnvelopeId);
      expect(review.toCheck, isEmpty);
      expect(review.newRules, {'GARAGE DUPONT': newCarEnvelopeId});
      expect(
        proposedFor(proposalsOf(review, novemberRange), newCarEnvelopeId),
        euros(190),
      );
      // Moved elsewhere, Car is no longer used, nor listed (edge cases).
      review = review.move(garage, 'transport');
      expect(
        proposalsOf(review, novemberRange).map((p) => p.envelopeId),
        isNot(contains(newCarEnvelopeId)),
      );
    });

    test('AC9, AC12: Habitat Protect chosen from its row goes to Insurance: '
        '70 € (66.70 €), Misc empty', () {
      final review = alex().placePayee('HABITAT PROTECT', 'insurance');
      expect(review.entries[1].envelopeId, 'insurance');
      expect(review.entries[1].source, PlacementSource.person);
      expect(review.newRules, {'HABITAT PROTECT': 'insurance'});
      final proposals = proposalsOf(review, novemberRange);
      expect(proposedFor(proposals, 'insurance'), euros(70));
      expect(proposals.map((p) => p.envelopeId), isNot(contains('misc')));
      final habitat = findRecurring(review.entries)
          .firstWhere((c) => c.payee == 'Habitat Protect');
      expect(habitat.envelopeId, 'insurance');
      expect(habitat.envelopeToChoose, isFalse);
    });

    test('AC9: every line of the payee moves, older ones and refunds '
        'too; without "Always for", no rule', () {
      final lines = [
        line('2026-09-03', -24.1, 'PRLV SEPA HABITAT PROTECT 0042'),
        line('2026-10-03', -24.1, 'PRLV SEPA HABITAT PROTECT 0042'),
        line('2026-10-20', 5, 'HABITAT PROTECT 0042'),
        line('2026-11-03', -24.1, 'PRLV SEPA HABITAT PROTECT 0042'),
      ];
      var review = ImportReview.analyze(
        lines,
        envelopes: quickStart,
        sizing: novemberRange.sizingPeriod(rule),
      );
      // The refund goes with its lines (edge cases).
      expect(review.entries.map((e) => e.envelopeId), everyElement('misc'));
      expect(review.toCheck, isEmpty);
      review = review.placePayee('HABITAT PROTECT', 'insurance');
      review = review.placePayee('HABITAT PROTECT', 'home', always: false);
      expect(review.entries.map((e) => e.envelopeId), everyElement('home'));
      expect(review.newRules, isEmpty);
    });

    test('AC10, AC19: the Settings example; Streamly Fr in Subscriptions '
        'keeps it at 20 €', () {
      final lines = [
        for (final month in ['09', '10', '11']) ...[
          line('2026-$month-05', -15.99, 'PRLV SEPA NETFLIX.COM'),
          line('2026-$month-05', -1.99, 'PRLV SEPA STREAMLY FR'),
        ],
        line('2026-11-12', -186, 'GARAGE DUPONT 11/11 CARTE X482'),
        line('2026-11-20', -45, 'INTERFLORA 19/11 CARTE X482'),
      ];
      final range = ImportRange(d('2026-09-01'), d('2026-11-30'));
      final netflix = monthly('netflix', 15.99, 5, 'subs');
      var review = ImportReview.analyze(
        lines,
        envelopes: sam,
        recurringRules: [netflix],
        sizing: range.sizingPeriod(rule),
      );
      final streamly = review.entries[5];
      expect(streamly.payee, 'Streamly Fr');
      expect(streamly.envelopeId, 'misc');
      expect(streamly.source, PlacementSource.miscForNow);
      expect(review.toCheckGroups.map((g) => g.payee), ['Garage Dupont']);
      expect(review.entries[7].envelopeId, newGiftsEnvelopeId);

      review = review.placePayee(streamly.payeeKey, 'subs');
      review = review.move(review.toCheck.single, newCarEnvelopeId);
      final allocations = {
        for (final e in sam) e.id: euros(e.id == 'subs' ? 20 : 50),
      };
      final proposals = proposalsOf(review, range, allocations: allocations);
      final subs = proposals.firstWhere((p) => p.envelopeId == 'subs');
      expect(subs.basis.total, euros(17.98));
      expect(subs.proposed, euros(20));
      expect(subs.ticked, isFalse);
      expect(proposedFor(proposals, newCarEnvelopeId), euros(190));
      final gifts = proposals.firstWhere(
        (p) => p.envelopeId == newGiftsEnvelopeId,
      );
      expect(gifts.proposed, euros(0));
      expect(gifts.noLineCounted, isTrue);
      expect(review.newRules, {
        'STREAMLY FR': 'subs',
        'GARAGE DUPONT': newCarEnvelopeId,
      });

      // Streamly Fr is a new recurring payment in Subscriptions, ticked.
      final recurring = recurringProposals(
        findRecurring(review.entries),
        rules: [netflix],
        today: d('2026-12-12'),
      );
      final added = recurring.whereType<NewRecurringProposal>().single;
      expect(added.candidate.payee, 'Streamly Fr');
      expect(added.candidate.envelopeId, 'subs');
      expect(added.ticked, isTrue);
    });

    test('AC8: matched by payee key, the payee goes to that payment\'s '
        'envelope, sure; by amount and date, a guess', () {
      final lines = [
        line('2026-10-04', -29.9, 'PRLV SEPA CLUB FORME PLUS'),
        line('2026-11-04', -29.9, 'PRLV SEPA CLUB FORME PLUS'),
        line('2026-11-09', -23.5, 'PRLV SEPA SAUR EAUX 0042'),
      ];
      final review = ImportReview.analyze(
        lines,
        envelopes: sam,
        recurringRules: [
          monthly('gym', 29.9, 4, 'health', payeeKey: 'CLUB FORME PLUS'),
          monthly('water', 23.5, 10, 'energy'),
        ],
        sizing: novemberRange.sizingPeriod(rule),
      );
      expect(review.entries.map((e) => e.envelopeId), [
        'health',
        'health',
        'energy',
      ]);
      expect(
        review.entries.map((e) => e.source),
        everyElement(PlacementSource.recurring),
      );
      expect(review.entries.map((e) => e.guess), [false, false, true]);
      expect(review.toCheck, isEmpty);
      expect(review.guessGroups.map((g) => g.payee), ['Saur Eaux']);
    });

    test('a payment whose envelope is archived leaves the payee in Misc for '
        'now', () {
      final envelopes = [
        ...sam,
        Envelope(
          id: 'sport',
          name: 'Sport',
          sortOrder: 9,
          archivedOn: d('2026-06-01'),
        ),
      ];
      final review = ImportReview.analyze(
        [line('2026-11-04', -29.9, 'PRLV SEPA CLUB FORME PLUS')],
        envelopes: envelopes,
        recurringRules: [
          monthly('gym', 29.9, 4, 'sport', payeeKey: 'CLUB FORME PLUS'),
        ],
      );
      expect(review.entries.single.envelopeId, 'misc');
      expect(review.entries.single.source, PlacementSource.miscForNow);
    });

    test('AC13: a recurring payee placed by a guess stays in Guesses to '
        'check', () {
      final review = ImportReview.analyze([
        line('2026-11-14', -74, 'PRLV SEPA TOTALENERGIES ELECTRICITE'),
      ], envelopes: sam);
      expect(review.guessGroups.single.envelopeId, 'energy');
      final candidate = findRecurring(review.entries).single;
      expect(candidate.envelopeId, 'energy');
      expect(candidate.envelopeToChoose, isFalse);
    });

    test('AC11: Put the rest in Misc and Ignore the rest leave recurring '
        'payees alone; a line ticked back from Ignored is to check', () {
      final review = alex();
      final misc = review.putToCheckIn('misc');
      expect(misc.entries[1].source, PlacementSource.miscForNow);
      expect(misc.entries[3].source, PlacementSource.misc);
      final ignored = review.ignoreRest();
      expect(ignored.entries[1].leftOut, isFalse);
      expect(ignored.entries[1].envelopeId, 'misc');
      expect(ignored.notCounted, [3]);

      final transfers = ImportReview.analyze([
        line('2026-10-02', -100, 'VIR INTERNE VERS LIVRET'),
        line('2026-11-02', -100, 'VIR INTERNE VERS LIVRET'),
      ], envelopes: quickStart).setIgnored(1, ignored: false);
      expect(transfers.toCheck, [1]);
    });
  });

  group('envelopes the import uses (R6, R7)', () {
    test('AC6: an envelope the import creates used only by a ticked '
        'recurring payment is listed at 0 €, no line counted', () {
      // A single AXA line in October, before the sizing period (November).
      final range = ImportRange(d('2026-10-01'), d('2026-11-30'));
      final review = ImportReview.analyze(
        [
          line('2026-10-02', -38.2, 'PRLV SEPA AXA FRANCE IARD'),
          line('2026-11-10', -40, 'MONOPRIX PARIS 09/11 CARTE X482'),
        ],
        envelopes: sam,
        sizing: range.sizingPeriod(rule),
      );
      expect(review.entries.first.envelopeId, newInsuranceEnvelopeId);
      expect(proposalsOf(review, range).map((p) => p.envelopeId), [
        'groceries',
      ]);
      final withRecurring = proposalsOf(
        review,
        range,
        recurringEnvelopeIds: [newInsuranceEnvelopeId, 'groceries', null],
      );
      expect(withRecurring.map((p) => p.envelopeId), [
        'groceries',
        newInsuranceEnvelopeId,
      ]);
      expect(withRecurring.last.proposed, euros(0));
      expect(withRecurring.last.noLineCounted, isTrue);
    });
  });
}
