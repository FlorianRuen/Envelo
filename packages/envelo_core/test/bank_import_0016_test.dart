// Spec 0016: ignore the rest, insurers, Car, Gifts, health refunds, yearly
// payments. Every label, amount and reference is invented (ADR 0009).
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

/// The quick start's template envelopes before spec 0016 (spec 0003, R4).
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

ImportEntry placed(ImportLine l, {List<Envelope>? envelopes}) =>
    analyzeImportLines([l], envelopes: envelopes ?? templates).single;

void main() {
  group("the label's words (R11, R12, R14)", () {
    const tax = 'PRLV SEPA DIRECTION GENERALE DE SOLDE IMPOT 7740123456';

    test('AC8: the Crédit Mutuel tax form goes to Taxes, not as a guess', () {
      expect(payeeKeyOf(tax), 'DIRECTION GENERALE DE');
      expect(labelWordsOf(tax), 'DIRECTION GENERALE DE SOLDE IMPOT');
      final entry = placed(line('2026-11-15', -312, tax));
      expect(entry.envelopeId, newTaxesEnvelopeId);
      expect(entry.guess, isFalse);
      expect(entry.source, PlacementSource.keyword);
    });

    test('the key decides when it holds a keyword', () {
      // UBER is in the key; RESTAURANT only after the 32nd character.
      final entry = placed(
        line('2026-11-10', -18, 'PRLV SEPA UBER BV AMSTERDAM NL RESTAURANT'),
      );
      expect(entry.payeeKey, 'UBER BV AMSTERDAM NL R');
      expect(entry.envelopeId, 'transport');
      expect(entry.guess, isFalse);
    });

    test('R14: the OFX line cut at 32 characters is to check, the CSV one '
        'placed; a rule from either places both', () {
      final csv = line('2026-11-15', -312, tax);
      final ofx = line('2026-11-15', -312, tax.substring(0, 32));
      final entries = analyzeImportLines([csv, ofx], envelopes: templates);
      expect(entries[0].envelopeId, newTaxesEnvelopeId);
      expect(entries[1].envelopeId, isNull);
      expect(entries[0].payeeKey, entries[1].payeeKey);
      final withRule = analyzeImportLines(
        [csv, ofx],
        envelopes: templates,
        rules: [PayeeRule(payeeKey: entries[0].payeeKey, envelopeId: 'home')],
      );
      expect(withRule.map((e) => e.envelopeId), ['home', 'home']);
    });

    test('AC9: short keywords match whole words only (R12)', () {
      for (final label in [
        'PRLV SEPA ACM IARD SA',
        'PRLV SEPA MMA IARD',
        'PRLV SEPA GMF ASSURANCES',
        'PRLV SEPA AXA FRANCE VIE',
      ]) {
        expect(
          placed(line('2026-11-03', -40, label)).envelopeId,
          newInsuranceEnvelopeId,
          reason: label,
        );
      }
      for (final label in [
        'LACMA BOUTIQUE PARIS 03/11 CARTE X482',
        'EMMA CAFE LYON 03/11 CARTE X482',
      ]) {
        expect(
          placed(line('2026-11-03', -12, label)).envelopeId,
          isNull,
          reason: label,
        );
      }
    });
  });

  group('priority (R15, R16)', () {
    test('AC10: a sure keyword, then the longest, then the first row', () {
      void expectPlaced(String label, String envelope, {required bool guess}) {
        final entry = placed(line('2026-11-10', -20, label));
        expect(entry.envelopeId, envelope, reason: label);
        expect(entry.guess, guess, reason: label);
      }

      expectPlaced('UBER EATS PARIS 09/11 CARTE X482', 'outings', guess: true);
      expectPlaced(
        'UBER TRIP PARIS 09/11 CARTE X482',
        'transport',
        guess: false,
      );
      expectPlaced(
        'INTERMARCHE STATION LYON 09/11 CARTE X482',
        newCarEnvelopeId,
        guess: true,
      );
      expectPlaced('VIR ASSURANCE VIE PLACEMENT', 'savings', guess: true);
      expectPlaced(
        'CARREFOUR MARKET PARIS 09/11 CARTE X482',
        'groceries',
        guess: false,
      );
      // A driving school is Car, not Children's ECOLE.
      expectPlaced(
        'AUTO ECOLE DU PARC 09/11 CARTE X482',
        newCarEnvelopeId,
        guess: true,
      );
    });

    test('AC11: TotalEnergies and ENI by direct debit are Energy, by card '
        'Car', () {
      final debit = placed(
        line('2026-11-14', -74, 'PRLV SEPA TOTALENERGIES ELECTRICITE'),
      );
      expect(debit.envelopeId, 'energy');
      expect(debit.guess, isTrue);
      final card = placed(
        line('2026-11-06', -61.3, 'TOTALENERGIES LYON 05/11 CARTE X482'),
      );
      expect(card.envelopeId, newCarEnvelopeId);
      expect(card.guess, isFalse);
      final eniGas = placed(line('2026-11-14', -52, 'PRLV SEPA ENI GAZ'));
      expect(eniGas.envelopeId, 'energy');
      expect(eniGas.guess, isFalse);
      final eniOfx = placed(
        line('2026-11-14', -52, 'ENI GAZ ET POWER', type: 'DIRECTDEBIT'),
      );
      expect(eniOfx.envelopeId, 'energy');
      final eniFuel = placed(
        line('2026-11-06', -48, 'ENI STATION AUTOROUTE 05/11 CARTE X482'),
      );
      expect(eniFuel.envelopeId, newCarEnvelopeId);
    });
  });

  group('the table (R17)', () {
    test('AC12: one label per new group lands in its row', () {
      final expected = {
        'ESSO EXPRESS LYON 05/11 CARTE X482': newCarEnvelopeId,
        'STATION U VILLEURBANNE 05/11 CARTE X482': newCarEnvelopeId,
        'IONITY BORNE A7 05/11 CARTE X482': newCarEnvelopeId,
        'APRR VILLEFRANCHE 07/11 CARTE X482': newCarEnvelopeId,
        'VINCI AUTOROUTES ASF 07/11 CARTE X482': newCarEnvelopeId,
        'INDIGO GARE PART DIEU 11/11 CARTE X482': newCarEnvelopeId,
        'PAYBYPHONE LYON 11/11 CARTE X482': newCarEnvelopeId,
        'NORAUTO BRON 11/11 CARTE X482': newCarEnvelopeId,
        'DEKRA CONTROLE TECHNIQUE 11/11 CARTE X482': newCarEnvelopeId,
        'PRLV SEPA ANTAI AMENDE': newCarEnvelopeId,
        'SNCF VOYAGEURS 11/11 CARTE X482': 'transport',
        'OUIGO PARIS 11/11 CARTE X482': 'transport',
        'LEROY MERLIN BRON 11/11 CARTE X482': newHomeEnvelopeId,
        'IKEA LYON 11/11 CARTE X482': newHomeEnvelopeId,
        'KIABI LYON 20/11 CARTE X482': newClothingEnvelopeId,
        'H&M LYON PART DIEU 20/11 CARTE X482': newClothingEnvelopeId,
        'PRLV SEPA CRECHE LES LUTINS': newChildrenEnvelopeId,
        'PRLV SEPA PAJEMPLOI URSSAF': newChildrenEnvelopeId,
        'CLINIQUE VETERINAIRE DU PARC 11/11 CARTE X482': newPetsEnvelopeId,
        'MAXI ZOO BRON 11/11 CARTE X482': newPetsEnvelopeId,
        'AIRBNB PAYMENTS 11/11 CARTE X482': newHolidaysEnvelopeId,
        'BOOKING.COM AMSTERDAM 11/11 CARTE X482': newHolidaysEnvelopeId,
        'EASYJET AIRLINE 11/11 CARTE X482': newHolidaysEnvelopeId,
        'INTERFLORA 19/11 CARTE X482': newGiftsEnvelopeId,
        'SMARTBOX GROUP 19/11 CARTE X482': newGiftsEnvelopeId,
        'KING JOUET BRON 19/11 CARTE X482': newGiftsEnvelopeId,
        'PRLV SEPA ACM IARD': newInsuranceEnvelopeId,
        'PRLV SEPA GENERALI IARD': newInsuranceEnvelopeId,
        'PRLV SEPA LUKO COVER': newInsuranceEnvelopeId,
        'PRLV SEPA PACIFICA': newInsuranceEnvelopeId,
        'PRLV SEPA SWISSLIFE PREVOYANCE': newInsuranceEnvelopeId,
        'PRLV SEPA ABEILLE IARD': newInsuranceEnvelopeId,
        'PRLV SEPA DRFIP AUVERGNE RHONE': newTaxesEnvelopeId,
        'PRLV SEPA MGEN COTISATION': 'health',
        'PRLV SEPA ALAN SA': 'health',
        'PRLV SEPA AG2R LA MONDIALE': 'health',
      };
      for (final MapEntry(key: label, value: envelope) in expected.entries) {
        expect(
          placed(line('2026-11-20', -30, label)).envelopeId,
          envelope,
          reason: label,
        );
      }
      for (final label in [
        'FNAC BELLECOUR 20/11 CARTE X482',
        'AMAZON EU SARL 20/11 CARTE X482',
      ]) {
        expect(
          placed(line('2026-11-20', -30, label)).envelopeId,
          isNull,
          reason: label,
        );
      }
    });

    test('AC13: PRLV SEPA ALLIANZ IARD lines are Insurance, monthly, not a '
        'subscription', () {
      final entries = analyzeImportLines([
        for (final month in ['09', '10', '11'])
          line(
            '2026-$month-03',
            -42.6,
            'PRLV SEPA ALLIANZ IARD ECH/03${month}26 ID EMETTEUR/FR99ZZZ123',
          ),
      ], envelopes: templates);
      expect(entries.map((e) => e.envelopeId).toSet(), {
        newInsuranceEnvelopeId,
      });
      final candidate = findRecurring(entries).single;
      expect(candidate.monthly, isTrue);
      expect(candidate.frequency, RecurrenceFrequency.monthly);
      expect(candidate.isSubscriptionIn('insurance'), isFalse);
    });

    test("AC14: the bank's categories", () {
      final home = placed(
        line(
          '2026-11-04',
          -24.1,
          'PRLV SEPA HABITAT PROTECT 0042',
          merchant: 'Habitat Protect',
          category: 'Assurance habitation et RC',
          parent: 'Logement',
        ),
      );
      expect(home.envelopeId, newInsuranceEnvelopeId);
      expect(home.guess, isTrue);
      expect(home.source, PlacementSource.bankCategory);
      final fuel = placed(
        line(
          '2026-11-04',
          -50,
          'CB STATION DU LAC 03/11',
          category: 'Carburant',
          parent: 'Transports',
        ),
      );
      expect(fuel.envelopeId, newCarEnvelopeId);
      final taxes = placed(
        line(
          '2026-11-04',
          -90,
          'PRLV SEPA MAIRIE DE VILLE',
          category: 'Impôts & Taxes',
        ),
      );
      expect(taxes.envelopeId, newTaxesEnvelopeId);
    });
  });

  group('new envelopes (R19, R20)', () {
    test('AC15: the seven envelopes, with their ids and icons, in order', () {
      expect(newImportEnvelopes.keys.toList(), [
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
        newGiftsEnvelopeId,
        newWithdrawalsEnvelopeId,
      ]);
      expect(
        {
          for (final id in [
            newCarEnvelopeId,
            newHomeEnvelopeId,
            newClothingEnvelopeId,
            newChildrenEnvelopeId,
            newPetsEnvelopeId,
            newHolidaysEnvelopeId,
            newGiftsEnvelopeId,
          ])
            id: newImportEnvelopes[id],
        },
        {
          'import:new-car': 'car',
          'import:new-home': 'furniture',
          'import:new-clothing': 'clothes',
          'import:new-children': 'children',
          'import:new-pets': 'pets',
          'import:new-holidays': 'holidays',
          'import:new-gifts': 'gifts',
        },
      );
    });

    test('AC15: an envelope of the person with the icon is used, whatever '
        'its name; an archived one is not', () {
      final bricolage = [
        ...templates,
        const Envelope(id: 'diy', name: 'Bricolage', icon: 'furniture'),
        Envelope(
          id: 'old-car',
          name: 'Voiture',
          icon: 'car',
          archivedOn: CalendarDate(2026, 1, 1),
        ),
      ];
      expect(
        placed(
          line('2026-11-11', -40, 'CASTORAMA BRON 11/11 CARTE X482'),
          envelopes: bricolage,
        ).envelopeId,
        'diy',
      );
      expect(
        placed(
          line('2026-11-11', -40, 'SHELL LYON 11/11 CARTE X482'),
          envelopes: bricolage,
        ).envelopeId,
        newCarEnvelopeId,
      );
    });
  });

  group('Gifts (R22 to R25)', () {
    final range = ImportRange(
      CalendarDate(2026, 11, 1),
      CalendarDate(2026, 11, 30),
    );
    final rule = PeriodRule.firstOfMonth;
    final current = rule.periodContaining(CalendarDate(2026, 12, 1));
    List<EnvelopeProposal> proposals(
      ImportReview review, {
      Map<String, Money> allocations = const {},
    }) => envelopeProposals(
      review.entries,
      range: range,
      rule: rule,
      current: current,
      currency: eur,
      currentAllocations: allocations,
    );

    test('AC17: a line in Gifts starts left out, counts nowhere, and counts '
        'again when moved out; a new Gifts is proposed at 0, ticked', () {
      var review = ImportReview.analyze([
        line('2026-11-20', -45, 'INTERFLORA 19/11 CARTE X482'),
      ], envelopes: templates);
      final gifts = review.entries.single;
      expect(gifts.envelopeId, newGiftsEnvelopeId);
      expect(gifts.leftOut, isTrue);
      expect(gifts.counts, isFalse);
      expect(review.toCheck, isEmpty);
      final proposal = proposals(review).single;
      expect(proposal.envelopeId, newGiftsEnvelopeId);
      expect(proposal.noLineCounted, isTrue);
      expect(proposal.proposed, Money.zero(eur));
      expect(proposal.ticked, isTrue);

      review = review.move(0, 'outings');
      expect(review.entries.single.leftOut, isFalse);
      expect(proposals(review).single.proposed, euros(50));

      // Moved back to Gifts by the person: left out again.
      review = review.move(0, newGiftsEnvelopeId);
      expect(review.entries.single.leftOut, isTrue);
    });

    test('AC17: an existing Gifts keeps its allocation, unticked; a line '
        'the person places there starts left out', () {
      final envelopes = [
        ...templates,
        const Envelope(id: 'presents', name: 'Presents', icon: 'gifts'),
      ];
      var review = ImportReview.analyze([
        line('2026-11-20', -45, 'INTERFLORA 19/11 CARTE X482'),
        line('2026-11-21', -30, 'LA BOUTIQUE DE JULIE 21/11 CARTE X482'),
      ], envelopes: envelopes);
      expect(review.giftsEnvelopeId, 'presents');
      expect(review.entries[0].envelopeId, 'presents');
      final proposal = proposals(
        review,
        allocations: {'presents': euros(100)},
      ).single;
      expect(proposal.noLineCounted, isTrue);
      expect(proposal.proposed, isNull);
      expect(proposal.current, euros(100));
      expect(proposal.ticked, isFalse);

      review = review.move(1, 'presents');
      expect(review.entries[1].leftOut, isTrue);
      // The person counts it.
      review = review.leaveOut(1, leftOut: false);
      expect(
        proposals(
          review,
          allocations: {'presents': euros(100)},
        ).single.proposed,
        euros(30),
      );
    });

    test('AC18: an existing envelope whose lines are all left out is listed '
        'with no line counted; a template of the quick start at 0', () {
      var review = ImportReview.analyze(
        [
          line('2026-11-15', -312, 'PRLV SEPA DGFIP IMPOT 2026'),
          line('2026-11-05', -60, 'MONOPRIX PARIS 04/11 CARTE X482'),
        ],
        envelopes: [
          ...templates,
          const Envelope(id: 'tx', name: 'Taxes', icon: 'taxes'),
        ],
      );
      review = review.leaveOut(0).leaveOut(1);
      final existing = proposals(
        review,
        allocations: {'tx': euros(50), 'groceries': euros(300)},
      );
      expect(existing.map((p) => p.envelopeId), ['tx', 'groceries']);
      expect(existing.every((p) => p.noLineCounted), isTrue);
      expect(existing.every((p) => p.proposed == null && !p.ticked), isTrue);
      // The quick start has no allocation yet: switched on at 0.
      final quickStart = proposals(review);
      expect(quickStart.every((p) => p.proposed == Money.zero(eur)), isTrue);
    });
  });

  group('health refunds (R26 to R29)', () {
    test('AC19: refunds lower Health; a mutual insurer is never a salary, '
        'a sick-leave allowance is', () {
      final lines = [
        line('2026-11-22', -46.4, 'PHARMACIE DES HALLES 21/11 CARTE X482'),
        line('2026-11-24', 17.5, 'VIR CPAM DU RHONE REMBT SOINS'),
        line('2026-11-25', 12, 'VIR HARMONIE MUTUELLE REMBT TRAITEMENT'),
        line('2026-11-26', 640, 'VIR CPAM DU RHONE INDEMNITES JOURNALIERES'),
        line('2026-11-27', 39.9, 'VIR BOUTIQUE SPORT REMBT'),
      ];
      final entries = analyzeImportLines(lines, envelopes: templates);
      expect(entries.map((e) => e.kind), [
        ImportLineKind.expense,
        ImportLineKind.refund,
        ImportLineKind.refund,
        ImportLineKind.salary,
        ImportLineKind.refund,
      ]);
      expect(entries.take(3).map((e) => e.envelopeId).toSet(), {'health'});
      // A shop refunding a return is not a health refund.
      expect(entries[4].envelopeId, isNull);
      final range = ImportRange(
        CalendarDate(2026, 11, 1),
        CalendarDate(2026, 11, 30),
      );
      final health = envelopeProposals(
        entries,
        range: range,
        rule: PeriodRule.firstOfMonth,
        current: PeriodRule.firstOfMonth.periodContaining(
          CalendarDate(2026, 12, 1),
        ),
        currency: eur,
      ).single;
      expect(health.basis.total, euros(16.9));
      expect(health.proposed, euros(20));
    });

    test('R27: a health credit over 500 every month is still a refund', () {
      final entries = analyzeImportLines([
        for (final month in ['09', '10', '11'])
          line('2026-$month-10', 820, 'VIR MGEN PRESTATIONS'),
      ], envelopes: templates);
      expect(entries.map((e) => e.kind).toSet(), {ImportLineKind.refund});
    });
  });

  group('looks yearly (R30 to R33)', () {
    final today = CalendarDate(2026, 12, 12);

    test('AC20: a single MAIF of 482.30 and a single AMAZON PRIME of 69.90 '
        'are yearly, unticked, on their day and month, after today', () {
      final entries = analyzeImportLines([
        line('2026-10-02', -482.3, 'PRLV SEPA MAIF CONTRAT AUTO'),
        line('2026-11-18', -69.9, 'AMAZON PRIME FR 17/11 CARTE X482'),
      ], envelopes: templates);
      expect(entries.every((e) => e.looksYearly), isTrue);
      final proposals = recurringProposals(
        findRecurring(entries),
        rules: const [],
        today: today,
      ).cast<NewRecurringProposal>();
      expect(
        [
          for (final p in proposals)
            '${p.candidate.payee} ${p.candidate.amount.toDecimalString()} '
                '${p.candidate.frequency.name} ${p.candidate.monthOfYear} '
                '${p.candidate.dayOfMonth} ${p.startDate} ${p.ticked} '
                '${p.candidate.foundFromOneLine}',
        ],
        [
          'Maif Contrat Auto 482.30 yearly 10 2 2027-10-02 false false',
          'Amazon Prime Fr 69.90 yearly 11 18 2027-11-18 false false',
        ],
      );
      // A yearly AMAZON PRIME is a subscription; a yearly MAIF is not (R32).
      expect(proposals.first.candidate.isSubscriptionIn('insurance'), isFalse);
      expect(
        proposals.last.candidate.isSubscriptionIn('subscriptions'),
        isTrue,
      );
    });

    test('AC20: a MAIF of 38.20 every month stays monthly; a monthly '
        'property tax seen once is not yearly; small amounts are not', () {
      final entries = analyzeImportLines([
        for (final month in ['09', '10', '11'])
          line('2026-$month-05', -38.2, 'PRLV SEPA MAIF HABITATION'),
        line('2026-11-15', -84, 'PRLV SEPA DGFIP TAXE FONCIERE MENSUALISATION'),
        line('2026-11-16', -149.99, 'PRLV SEPA GENERALI IARD'),
        line('2026-11-17', -6.99, 'AMAZON PRIME FR 16/11 CARTE X482'),
      ], envelopes: templates);
      expect(entries.any((e) => e.looksYearly), isFalse);
      final candidates = findRecurring(entries);
      expect(
        [for (final c in candidates) '${c.payee} ${c.frequency.name}'],
        [
          'Maif Habitation monthly',
          'DGFIP Taxe Fonciere Mensualisation monthly',
          'Generali Iard monthly',
          'Amazon Prime Fr monthly',
        ],
      );
      expect(candidates.first.monthly, isTrue);
      expect(candidates.skip(1).every((c) => c.foundFromOneLine), isTrue);
    });

    test('R30: yearly words, and Insurance from 150', () {
      final entries = analyzeImportLines([
        line('2026-10-15', -980, 'PRLV SEPA DGFIP TAXE FONCIERE 2026'),
        line('2026-11-08', -150, 'PRLV SEPA GENERALI IARD'),
        line('2026-11-09', -35, 'CLUB DE TENNIS COTISATION ANNUELLE'),
      ], envelopes: templates);
      expect(entries.map((e) => e.looksYearly), [true, true, true]);
      // The tennis club is to check: yearly, but not left out (no envelope).
      expect(entries[2].envelopeId, isNull);
      expect(entries[2].leftOut, isFalse);
      expect(entries[2].isToCheck, isTrue);
      expect(findRecurring(entries).map((c) => c.yearly), [true, true, true]);
    });

    test('AC21: a yearly line in the sizing period starts left out', () {
      final review = ImportReview.analyze([
        line('2026-11-18', -69.9, 'AMAZON PRIME FR 17/11 CARTE X482'),
        line('2026-11-05', -15.99, 'PRLV SEPA NETFLIX.COM ECH/051126'),
      ], envelopes: templates);
      expect(review.entries[0].looksYearly, isTrue);
      expect(review.entries[0].leftOut, isTrue);
      final proposal = envelopeProposals(
        review.entries,
        range: ImportRange(
          CalendarDate(2026, 11, 1),
          CalendarDate(2026, 11, 30),
        ),
        rule: PeriodRule.firstOfMonth,
        current: PeriodRule.firstOfMonth.periodContaining(today),
        currency: eur,
      ).single;
      expect(proposal.envelopeId, 'subscriptions');
      expect(proposal.proposed, euros(20));
      // Counted again by the person.
      expect(review.leaveOut(0, leftOut: false).entries[0].counts, isTrue);
    });

    test('the next yearly due date', () {
      expect(nextYearlyDueDate(2, 10, today), CalendarDate(2027, 10, 2));
      expect(nextYearlyDueDate(20, 12, today), CalendarDate(2026, 12, 20));
      expect(nextYearlyDueDate(12, 12, today), CalendarDate(2027, 12, 12));
      expect(
        nextYearlyDueDate(29, 2, CalendarDate(2027, 3, 1)),
        CalendarDate(2028, 2, 29),
      );
    });
  });

  group('subscriptions from the import (R8, R9)', () {
    test('AC5: insurers, loans, taxes and bank fees are never '
        'subscriptions; Netflix from one line and Internet & phone are', () {
      final entries = analyzeImportLines([
        line('2026-11-03', -42.6, 'PRLV SEPA ALLIANZ IARD'),
        line('2026-11-04', -99, 'COFIDIS 03/11 CARTE X482'),
        line('2026-11-05', -15.99, 'PRLV SEPA NETFLIX.COM ECH/051126'),
        line('2026-11-06', -19.99, 'PRLV SEPA FREE MOBILE'),
        line('2026-11-07', -8, 'F COTIS CARTE VISA'),
      ], envelopes: templates);
      final byPayee = {for (final c in findRecurring(entries)) c.payeeKey: c};
      expect(byPayee, hasLength(5));
      String? iconOf(String? id) =>
          templates.where((e) => e.id == id).firstOrNull?.icon ??
          newImportEnvelopes[id];
      expect(
        {
          for (final c in byPayee.values)
            c.payee: c.isSubscriptionIn(iconOf(c.envelopeId)),
        },
        {
          'Allianz Iard': false,
          'Cofidis': false,
          'Netflix.com': true,
          'Free Mobile': true,
          'F Cotis Visa': false,
        },
      );
      // In Misc, Netflix is still a subscription by its words; a streaming
      // payment a rule moved to Insurance is not.
      final netflix = byPayee.values.firstWhere(
        (c) => c.payee == 'Netflix.com',
      );
      expect(netflix.isSubscriptionIn('misc'), isTrue);
      expect(netflix.isSubscriptionIn('insurance'), isFalse);
      // AC6: all found from one line; only Netflix and Free Mobile read
      // "Looks like a subscription".
      expect(byPayee.values.every((c) => c.foundFromOneLine), isTrue);
    });

    test('R13: a Subscriptions keyword past the 32nd character makes the '
        'line recurring and a subscription', () {
      final entries = analyzeImportLines([
        line('2026-11-05', -11.99, 'PAIEMENT PAR CARTE MEDIA SERVICES SPOTIFY'),
      ], envelopes: templates);
      final candidate = findRecurring(entries).single;
      expect(candidate.subscriptionByWords, isTrue);
    });
  });

  group('ignore the rest (R1 to R4)', () {
    final lines = [
      line('2026-09-10', -9.99, 'LE PETIT ATELIER 09/09 CARTE X482'),
      line('2026-10-10', -9.99, 'LE PETIT ATELIER 09/10 CARTE X482'),
      line('2026-11-10', -9.99, 'LE PETIT ATELIER 09/11 CARTE X482'),
      line('2026-11-26', -6.2, 'BOULANGERIE MARTIN 26/11 CARTE X482'),
      line('2026-11-27', -23, 'LE COMPTOIR 27/11 CARTE X482'),
      line('2026-11-28', -40, 'MONOPRIX PARIS 27/11 CARTE X482'),
    ];
    final range = ImportRange(
      CalendarDate(2026, 9, 1),
      CalendarDate(2026, 11, 30),
    );
    final rule = PeriodRule.firstOfMonth;
    ImportReview analyze() => ImportReview.analyze(
      lines,
      envelopes: templates,
      sizing: range.sizingPeriod(rule),
    );
    List<EnvelopeProposal> proposals(ImportReview review) => envelopeProposals(
      review.entries,
      range: range,
      rule: rule,
      current: rule.periodContaining(CalendarDate(2026, 12, 1)),
      currency: eur,
    );

    // Le Petit Atelier is a recurring payee (three monthly lines): since
    // spec 0017, R9, it is not to check but in Misc for now, and "Ignore
    // the rest" leaves it there (R13, which amends R2).
    test('AC1: every payee to check of the sizing period is left out, '
        'without rules; Misc gets nothing more; Undo puts them back', () {
      final before = analyze();
      expect(before.toCheck, [3, 4]);
      expect(before.entries.take(3).map((e) => e.envelopeId), [
        'misc',
        'misc',
        'misc',
      ]);
      final toCheck = before.toCheck;
      final ignored = before.ignoreRest();
      expect(ignored.toCheck, isEmpty);
      expect(ignored.notCounted, [3, 4]);
      expect(ignored.newRules, isEmpty);
      expect(ignored.entries[2].leftOut, isFalse);
      expect(proposals(ignored).map((p) => p.envelopeId), [
        'misc',
        'groceries',
      ]);
      // "Put the rest in Misc" has nothing left to put there.
      expect(proposals(ignored.putToCheckIn('misc')).map((p) => p.envelopeId), [
        'misc',
        'groceries',
      ]);
      final undone = ignored.countAgain(toCheck);
      expect(undone.toCheck, toCheck);
      expect(undone.notCounted, isEmpty);
    });

    test('AC1: Undo leaves a line placed since then where it is', () {
      final before = analyze();
      final toCheck = before.toCheck;
      final placed = before.ignoreRest().move(4, 'outings', always: false);
      expect(placed.entries[4].counts, isTrue);
      final undone = placed.countAgain(toCheck);
      expect(undone.toCheck, [3]);
      expect(undone.entries[4].envelopeId, 'outings');
      expect(undone.entries[4].counts, isTrue);
    });

    test('AC2: one row per payee in the Ignored group; choosing an envelope '
        'counts them again', () {
      final ignored = analyze().ignoreRest();
      final groups = ignored.notCountedGroups;
      expect(groups.map((g) => '${g.payee} ${g.count} ${g.total}'), [
        'Le Comptoir 1 ${euros(23)}',
        'Boulangerie Martin 1 ${euros(6.2)}',
      ]);
      final placed = ignored.placeLines(groups.first.indexes, 'outings');
      expect(placed.notCounted, [3]);
      expect(placed.entries[4].counts, isTrue);
      expect(placed.newRules, {'LE COMPTOIR': 'outings'});
    });

    test('AC3: a payee recurring from three monthly lines is in Misc for '
        'now, its envelope to choose (spec 0017, R9)', () {
      final ignored = analyze().ignoreRest();
      final candidate = findRecurring(ignored.entries).single;
      expect(candidate.payee, 'Le Petit Atelier');
      expect(candidate.monthly, isTrue);
      expect(candidate.envelopeId, 'misc');
      expect(candidate.envelopeToChoose, isTrue);
    });
  });

  test('AC23: the existing budget example, three months, Crédit Mutuel', () {
    // Sam's budget: Rent, Groceries, Transport (60 €), Energy, Internet &
    // phone, Subscriptions (a recurring Netflix at 15.99 € on the 5th),
    // Health and Misc.
    final envelopes = [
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
    final netflixRule = RecurringRule(
      id: 'netflix',
      name: 'Netflix',
      envelopeId: 'subs',
      frequency: RecurrenceFrequency.monthly,
      dayOfMonth: 5,
      startDate: CalendarDate(2026, 1, 5),
      prices: [Effective(CalendarDate(2026, 1, 5), euros(15.99))],
    );
    final lines = [
      for (final month in ['09', '10'])
        for (final l in [
          line(
            '2026-$month-03',
            -42.6,
            'PRLV SEPA ALLIANZ IARD ECH/03${month}26',
          ),
          line('2026-$month-05', -15.99, 'PRLV SEPA NETFLIX.COM'),
          line('2026-$month-14', -74, 'PRLV SEPA TOTALENERGIES ELECTRICITE'),
        ])
          l,
      line('2026-10-02', -482.3, 'PRLV SEPA MAIF CONTRAT AUTO'),
      line('2026-11-03', -42.6, 'PRLV SEPA ALLIANZ IARD ECH/031126'),
      line('2026-11-05', -15.99, 'PRLV SEPA NETFLIX.COM'),
      line('2026-11-06', -61.3, 'TOTALENERGIES LYON 05/11 CARTE X482'),
      line('2026-11-08', -18.4, 'APRR VILLEFRANCHE 07/11 CARTE X482'),
      line('2026-11-12', -9, 'INDIGO GARE PART DIEU 11/11 CARTE X482'),
      line('2026-11-14', -74, 'PRLV SEPA TOTALENERGIES ELECTRICITE'),
      line(
        '2026-11-15',
        -312,
        'PRLV SEPA DIRECTION GENERALE DE SOLDE IMPOT 7740123456',
      ),
      line('2026-11-18', -69.9, 'AMAZON PRIME FR 17/11 CARTE X482'),
      line('2026-11-20', -45, 'INTERFLORA 19/11 CARTE X482'),
      line('2026-11-21', -38.97, 'KIABI LYON 20/11 CARTE X482'),
      line('2026-11-22', -46.4, 'PHARMACIE DES HALLES 21/11 CARTE X482'),
      line('2026-11-24', 17.5, 'VIR CPAM DU RHONE REMBT SOINS'),
      line('2026-11-25', 12, 'VIR HARMONIE MUTUELLE REMBT TRAITEMENT'),
      line('2026-11-26', -6.2, 'BOULANGERIE MARTIN 26/11 CARTE X482'),
      line('2026-11-27', -23, 'LE COMPTOIR 27/11 CARTE X482'),
      line('2026-11-28', 2410, 'VIR ACME SAS SALAIRE NOVEMBRE'),
    ];
    final rule = PeriodRule.firstOfMonth;
    final today = CalendarDate(2026, 12, 12);
    final current = rule.periodContaining(today);
    final range = ImportRange.of(
      lines.map((l) => l.date),
      bounds: [CalendarDate(2026, 9, 1), CalendarDate(2026, 11, 30)],
    )!;
    final sizing = range.sizingPeriod(rule);
    expect(sizing.period, rule.periodContaining(CalendarDate(2026, 11, 1)));

    var review = ImportReview.analyze(
      lines,
      envelopes: envelopes,
      sizing: sizing,
    );
    String? envelopeOf(String label) => review.entries
        .lastWhere((e) => e.line.label.startsWith(label))
        .envelopeId;
    expect(
      {
        for (final label in [
          'PRLV SEPA ALLIANZ',
          'TOTALENERGIES LYON',
          'APRR',
          'INDIGO',
          'PRLV SEPA TOTALENERGIES',
          'PRLV SEPA DIRECTION',
          'AMAZON PRIME',
          'INTERFLORA',
          'KIABI',
          'VIR CPAM',
          'VIR HARMONIE',
        ])
          label: envelopeOf(label),
      },
      {
        'PRLV SEPA ALLIANZ': newInsuranceEnvelopeId,
        'TOTALENERGIES LYON': newCarEnvelopeId,
        'APRR': newCarEnvelopeId,
        'INDIGO': newCarEnvelopeId,
        'PRLV SEPA TOTALENERGIES': 'energy',
        'PRLV SEPA DIRECTION': newTaxesEnvelopeId,
        'AMAZON PRIME': 'subs',
        'INTERFLORA': newGiftsEnvelopeId,
        'KIABI': newClothingEnvelopeId,
        'VIR CPAM': 'health',
        'VIR HARMONIE': 'health',
      },
    );
    expect(review.guessGroups.map((g) => g.payee), [
      'Totalenergies Electricite',
    ]);
    expect(
      review.entries
          .firstWhere((e) => e.line.label.startsWith('VIR HARMONIE'))
          .kind,
      ImportLineKind.refund,
    );

    // To check: Le Comptoir and Boulangerie Martin; Sam ignores them.
    expect(
      review.toCheckGroups.map((g) => '${g.payee} ${g.count} ${g.total}'),
      ['Le Comptoir 1 ${euros(23)}', 'Boulangerie Martin 1 ${euros(6.2)}'],
    );
    review = review.ignoreRest();
    expect(review.notCounted, hasLength(2));
    // Sam leaves the 312 € tax balance out.
    review = review.leaveOut(
      review.entries.indexWhere(
        (e) => e.line.label.startsWith('PRLV SEPA DIRECTION'),
      ),
    );

    final allocations = {
      for (final e in envelopes) e.id: euros(e.id == 'transport' ? 60 : 20),
    };
    final proposals = envelopeProposals(
      review.entries,
      range: range,
      rule: rule,
      current: current,
      currency: eur,
      currentAllocations: allocations,
    );
    expect(
      {
        for (final p in proposals)
          p.envelopeId: '${p.proposed?.toDecimalString()} ${p.ticked}',
      },
      {
        newInsuranceEnvelopeId: '50.00 true',
        'subs': '20.00 false',
        newCarEnvelopeId: '90.00 true',
        'energy': '80.00 true',
        newTaxesEnvelopeId: '0.00 true',
        newGiftsEnvelopeId: '0.00 true',
        newClothingEnvelopeId: '40.00 true',
        'health': '20.00 false',
      },
    );
    expect(proposals.where((p) => p.envelopeId == 'transport'), isEmpty);
    expect(proposals.where((p) => p.envelopeId == 'misc'), isEmpty);

    String? iconOf(String? id) =>
        envelopes.where((e) => e.id == id).firstOrNull?.icon ??
        newImportEnvelopes[id];
    final recurring = recurringProposals(
      findRecurring(review.entries),
      rules: [netflixRule],
      today: today,
    ).cast<NewRecurringProposal>();
    expect(
      [
        for (final p in recurring)
          '${p.candidate.payee} ${p.candidate.amount.toDecimalString()} '
              '${p.candidate.frequency.name} ${p.startDate} ${p.ticked} '
              'subscription: ${p.candidate.isSubscriptionIn(iconOf(p.candidate.envelopeId))}',
      ],
      [
        'Allianz Iard 42.60 monthly 2027-01-03 true subscription: false',
        'Totalenergies Electricite 74.00 monthly 2026-12-14 true '
            'subscription: false',
        'Maif Contrat Auto 482.30 yearly 2027-10-02 false subscription: false',
        'Direction Generale De Solde Impot 312.00 monthly 2026-12-15 false '
            'subscription: false',
        'Amazon Prime Fr 69.90 yearly 2027-11-18 false subscription: true',
      ],
    );
    final salaries = findSalaries(
      review.entries,
      range: range,
      rule: rule,
      current: current,
      currency: eur,
    );
    expect(salaries.map((s) => s.payee), ['Acme SAS Salaire']);
  });
}
