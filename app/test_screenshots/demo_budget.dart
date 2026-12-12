import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';

/// "Today" in every screenshot (spec 0001, R3): a Saturday in the middle of
/// the December period.
final demoToday = CalendarDate.parse('2026-12-12');

Money _eur(num amount) => Money((amount * 100).round(), Currency.eur);
CalendarDate _december(int day) => CalendarDate(2026, 12, day);

/// The made-up budget of the screenshots (spec 0001, R2), in English or
/// French. No real person: household "Alex", 2,400 € a month, period
/// starting on the 1st.
///
/// On 12 December: Rent and Subscriptions on track, Groceries near its
/// limit (278.40 € of 320 €), Outings overspent (172.50 € of 150 €), Gifts
/// at 0 € and not used (spec 0017).
///
/// The budget started in July: July to November have their spending, for
/// Reports and each envelope's last periods (spec 0013), with a car repair
/// that takes August above the income.
class DemoBudget {
  DemoBudget(this.language) : _fr = language == 'fr';

  final String language;
  final bool _fr;

  String _t(String en, String fr) => _fr ? fr : en;

  String get rent => _t('Rent', 'Loyer');
  String get groceries => _t('Groceries', 'Courses');
  String get outings => _t('Outings', 'Sorties');
  String get subscriptions => _t('Subscriptions', 'Abonnements');
  String get gifts => _t('Gifts', 'Cadeaux');
  String get misc => _t('Misc', 'Divers');

  /// The buttons of the quick start (spec 0003).
  String get getStarted => _t('Get started', 'Commencer');
  String get next => _t('Next', 'Suivant');

  /// The "Edit" pill of an envelope's screen (spec 0008, R10).
  String get edit => _t('Edit', 'Modifier');

  /// The recurring payment of the `recurring-editor` screenshot (spec 0008).
  String get videoStreaming => _t('Video streaming', 'Streaming vidéo');

  /// The instalment plan of the budget and of the `recurring-instalments`
  /// screenshot (spec 0018).
  String get washingMachine => _t('Washing machine', 'Lave-linge');

  /// The "+" of Recurring, and the Instalments segment of the editor's
  /// kind (spec 0018, R2).
  String get newRecurring => _t('New recurring payment', 'Nouveau prélèvement');
  String get instalmentsKind => _t('Instalments', 'En plusieurs fois');

  /// The bank export screen (spec 0009).
  String get pasteContent => _t('Paste the content', 'Coller le contenu');
  String get read => _t('Read', 'Lire');

  /// Two months of a made-up bank export for the import review (spec
  /// 0009): invented payees and amounts, in a Crédit Mutuel-like layout.
  String get bankExport => [
    'Date;Libellé;Débit;Crédit',
    '01/10/2026;PRLV SEPA FONCIA LOYER;-850,00;',
    '03/10/2026;CARREFOUR MARKET;-92,40;',
    '05/10/2026;PRLV SEPA NETFLIX.COM;-13,49;',
    '09/10/2026;SPOTIFY CARTE X1234;-10,99;',
    '12/10/2026;LIDL;-48,10;',
    '17/10/2026;BRASSERIE DU PORT;-42,00;',
    '20/10/2026;E.LECLERC;-118,60;',
    '25/10/2026;VIR ACME SAS SALAIRE;;2400,00',
    '28/10/2026;BOULANGERIE DU MARCHE;-12,40;',
    '01/11/2026;PRLV SEPA FONCIA LOYER;-850,00;',
    '04/11/2026;CARREFOUR MARKET;-104,15;',
    '05/11/2026;PRLV SEPA NETFLIX.COM;-15,99;',
    '09/11/2026;SPOTIFY CARTE X1234;-10,99;',
    '14/11/2026;LIDL;-51,30;',
    '19/11/2026;CINEMA PATHE;-24,00;',
    '22/11/2026;RETRAIT DAB;-60,00;',
    '25/11/2026;VIR ACME SAS SALAIRE;;2450,00',
    '29/11/2026;E.LECLERC;-97,20;',
    '30/11/2026;BOULANGERIE DU MARCHE;-9,80;',
  ].join('\n');

  SetupPlan get plan => SetupPlan(
    currency: Currency.eur,
    periodStartDay: 1,
    defaultEnvelopeName: misc,
    members: [
      MemberDraft(
        name: 'Alex',
        incomes: [
          IncomeDraft(label: _t('Salary', 'Salaire'), amount: _eur(2400)),
        ],
      ),
    ],
    envelopes: [
      EnvelopeDraft(name: rent, allocation: _eur(850), icon: 'home'),
      EnvelopeDraft(name: groceries, allocation: _eur(320), icon: 'groceries'),
      EnvelopeDraft(name: outings, allocation: _eur(150), icon: 'outings'),
      EnvelopeDraft(
        name: subscriptions,
        allocation: _eur(45),
        icon: 'subscriptions',
      ),
      // At 0 €, nothing spent: off Home, under No amount in Envelopes
      // (spec 0017, R17, R18).
      EnvelopeDraft(name: gifts, allocation: _eur(0), icon: 'gifts'),
    ],
    // Rent is a direct debit. Subscriptions (spec 0011): music renews
    // soon, the phone plan is committed until June, video streaming and the
    // car insurance can be cancelled now (the insurance renews on 1 March).
    // A washing machine, 200 € paid in 4 from 8 November (spec 0018): 50.00 €
    // on 8 November and 8 December, 2 payments left. Misc stays on track.
    recurringRules: [
      _monthly(rent, _t('Rent', 'Loyer'), 1, 850),
      _monthly(subscriptions, videoStreaming, 5, 13.49, subscription: true),
      _monthly(
        subscriptions,
        _t('Music', 'Musique'),
        20,
        10.99,
        subscription: true,
        commitmentEnd: CalendarDate(2026, 1, 20),
        renewalMonths: 12,
      ),
      _monthly(
        subscriptions,
        _t('Phone plan', 'Forfait mobile'),
        25,
        15.99,
        subscription: true,
        commitmentEnd: CalendarDate(2027, 6, 25),
      ),
      RecurringRuleDraft(
        name: _t('Car insurance', 'Assurance auto'),
        envelopeName: misc,
        frequency: RecurrenceFrequency.yearly,
        dayOfMonth: 1,
        monthOfYear: 3,
        prices: [Effective(CalendarDate(2026, 1, 1), _eur(480))],
        kind: RecurringKind.subscription,
        commitmentEnd: CalendarDate(2026, 3, 1),
        renewalMonths: 12,
      ),
      RecurringRuleDraft(
        name: washingMachine,
        envelopeName: misc,
        kind: RecurringKind.instalments,
        frequency: RecurrenceFrequency.monthly,
        dayOfMonth: 8,
        startDate: CalendarDate(2026, 11, 8),
        endDate: CalendarDate(2027, 2, 8),
        prices: [Effective(CalendarDate(2026, 11, 8), _eur(50))],
      ),
    ],
  );

  RecurringRuleDraft _monthly(
    String envelope,
    String name,
    int day,
    num amount, {
    bool subscription = false,
    CalendarDate? commitmentEnd,
    int? renewalMonths,
  }) => RecurringRuleDraft(
    name: name,
    envelopeName: envelope,
    frequency: RecurrenceFrequency.monthly,
    dayOfMonth: day,
    prices: [Effective(CalendarDate(2026, 1, 1), _eur(amount))],
    kind: subscription ? RecurringKind.subscription : RecurringKind.directDebit,
    commitmentEnd: commitmentEnd,
    renewalMonths: renewalMonths,
  );

  /// Expenses of the period, one per day so that their order never depends
  /// on generated ids.
  List<({int day, String envelope, num amount, String description})>
  get expenses => [
    (
      day: 2,
      envelope: groceries,
      amount: 64.20,
      description: _t('Supermarket', 'Supermarché'),
    ),
    (
      day: 3,
      envelope: outings,
      amount: 24.00,
      description: _t('Cinema', 'Cinéma'),
    ),
    (
      day: 4,
      envelope: groceries,
      amount: 12.80,
      description: _t('Bakery', 'Boulangerie'),
    ),
    (
      day: 6,
      envelope: outings,
      amount: 68.50,
      description: _t('Restaurant', 'Restaurant'),
    ),
    (
      day: 7,
      envelope: groceries,
      amount: 88.35,
      description: _t('Supermarket', 'Supermarché'),
    ),
    (
      day: 8,
      envelope: misc,
      amount: 18.90,
      description: _t('Hardware store', 'Bricolage'),
    ),
    (
      day: 9,
      envelope: groceries,
      amount: 23.15,
      description: _t('Market', 'Marché'),
    ),
    (
      day: 10,
      envelope: outings,
      amount: 80.00,
      description: _t('Concert', 'Concert'),
    ),
    (
      day: 11,
      envelope: groceries,
      amount: 89.90,
      description: _t('Supermarket', 'Supermarché'),
    ),
  ];

  /// The spending of July to November, by month: Rent, Groceries,
  /// Outings, Subscriptions and Misc.
  static const _pastMonths = {
    7: (rent: 850, groceries: 301.20, outings: 132.00, misc: 46.30),
    8: (rent: 850, groceries: 334.60, outings: 186.50, misc: 1062.10),
    9: (rent: 850, groceries: 298.10, outings: 121.40, misc: 64.80),
    10: (rent: 850, groceries: 342.00, outings: 158.00, misc: 35.00),
    11: (rent: 850, groceries: 315.30, outings: 141.20, misc: 51.90),
  };

  /// Creates the budget in [repository], as if set up on 1 December and
  /// used until [demoToday], with the periods since July before it.
  Future<void> create(BudgetRepository repository) async {
    await repository.completeSetup(plan, today: _december(1));
    final snapshot = (await repository.loadSnapshot())!;
    final envelopes = {
      for (final envelope in snapshot.data.envelopes)
        envelope.name: envelope.id,
    };
    await repository.setAllocation(
      envelopes[misc]!,
      from: _december(1),
      amount: _eur(80),
    );
    final july = CalendarDate(2026, 7, 1);
    for (final (name, amount) in [
      (rent, 850),
      (groceries, 320),
      (outings, 150),
      (subscriptions, 45),
      (misc, 80),
    ]) {
      await repository.setAllocation(
        envelopes[name]!,
        from: july,
        amount: _eur(amount),
      );
    }
    await repository.setIncomeAmount(
      snapshot.data.incomes.single.id,
      from: july,
      amount: _eur(2400),
    );
    for (final MapEntry(key: month, value: spent) in _pastMonths.entries) {
      for (final (day, envelope, amount) in [
        (1, rent, spent.rent),
        (9, groceries, spent.groceries),
        (14, outings, spent.outings),
        (20, subscriptions, 40.47),
        (23, misc, spent.misc),
      ]) {
        await repository.addTransaction(
          date: CalendarDate(2026, month, day),
          amount: _eur(amount),
          envelopeId: envelopes[envelope]!,
        );
      }
    }
    for (final expense in expenses) {
      await repository.addTransaction(
        date: _december(expense.day),
        amount: _eur(expense.amount),
        envelopeId: envelopes[expense.envelope]!,
        description: expense.description,
      );
    }
    await repository.postDueOccurrences(today: demoToday);
  }
}
