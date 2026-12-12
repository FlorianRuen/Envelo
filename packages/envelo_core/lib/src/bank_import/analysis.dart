import '../calendar_date.dart';
import '../entities.dart';
import '../money.dart';
import 'payee.dart';

/// One line of a bank export, as the import reads it (spec 0009).
final class ImportLine {
  const ImportLine({
    required this.date,
    required this.amount,
    required this.label,
    this.merchant,
    this.category,
    this.parentCategory,
    this.bankType,
  });

  final CalendarDate date;

  /// Negative for a debit, positive for a credit.
  final Money amount;

  /// The bank's label, as written.
  final String label;

  /// The bank's cleaned merchant name, when the file has one (R11).
  final String? merchant;

  /// The bank's own category and its parent, when the file has them (R17).
  final String? category;
  final String? parentCategory;

  /// OFX `TRNTYPE` (`DEBIT`, `ATM`, `DIRECTDEBIT`…), when known.
  final String? bankType;
}

/// What a line is (R13).
enum ImportLineKind {
  /// Feeds the income amounts (R28, R29); not placed in an envelope.
  salary,

  /// Goes to the Withdrawals envelope (R15).
  withdrawal,

  /// The monthly total of a deferred-debit card: ignored by default (R14).
  cardTotal,

  /// A transfer to the person's own accounts: ignored by default (R14).
  ownTransfer,

  /// A debit, placed in an envelope.
  expense,

  /// A credit that is not a salary, placed in an envelope; it lowers what
  /// the envelope spent (R16).
  refund,
}

/// How a line got its envelope (R17).
enum PlacementSource {
  /// A payee rule saved by an earlier import or by the person.
  rule,

  /// A keyword of the built-in table.
  keyword,

  /// The bank's own category.
  bankCategory,

  /// Cash withdrawals (R15).
  withdrawals,

  /// Moved or confirmed by the person during this import.
  person,

  /// "Put them in Misc" (R32).
  misc,

  /// A recurring payee with no envelope that matches a recurring payment
  /// of the budget: its envelope (spec 0017, R9, case 1). A guess when
  /// matched by amount and date, sure when matched by payee key.
  recurring,

  /// A recurring payee with no envelope that matches none of the budget's
  /// recurring payments: in Misc until the person chooses its envelope
  /// from its Recurring row (spec 0017, R9, case 2; R10).
  miscForNow,

  /// No envelope yet: to check.
  none,
}

/// A saved payee rule (C6): lines whose payee key holds [payeeKey] go to
/// [envelopeId].
final class PayeeRule {
  const PayeeRule({required this.payeeKey, required this.envelopeId});

  final String payeeKey;
  final String envelopeId;
}

/// One line of the import with what Envelo made of it. Immutable: the
/// review replaces entries as the person changes them.
final class ImportEntry {
  const ImportEntry({
    required this.line,
    required this.payee,
    required this.payeeKey,
    required this.kind,
    this._labelWords,
    this.envelopeId,
    this.source = PlacementSource.none,
    this.guess = false,
    this.leftOut = false,
    this.ignored = false,
    this.looksYearly = false,
  });

  final ImportLine line;

  /// Shown (R10, R11).
  final String payee;

  /// Matched (R12).
  final String payeeKey;

  final String? _labelWords;

  /// The whole label's words (spec 0016, R11), where keywords are looked
  /// for when the key holds none.
  String get labelWords => _labelWords ?? labelWordsOf(line.label);

  final ImportLineKind kind;

  /// The envelope it counts in; null when it is to check, a salary, or
  /// ignored.
  final String? envelopeId;
  final PlacementSource source;

  /// Placed by a guess, not confirmed yet (R18).
  final bool guess;

  /// Left out of the calculation (R23): by the person, by "Ignore the
  /// rest" when it has no envelope (spec 0016, R1), or from the start in
  /// Gifts and for a yearly payment (spec 0016, R22, R33).
  final bool leftOut;

  /// In the Ignored group, unticked (R14). Card totals and own transfers
  /// start ignored; ticking one back makes it an expense to place.
  final bool ignored;

  /// The only expense line of its payee in the files, and a yearly payment
  /// by its words or its envelope and amount (spec 0016, R30).
  final bool looksYearly;

  /// Whether the line is placed in envelopes at all: expenses, refunds,
  /// withdrawals, and the ignored kinds ticked back.
  bool get isPlaceable => switch (kind) {
    ImportLineKind.salary => false,
    ImportLineKind.cardTotal || ImportLineKind.ownTransfer => !ignored,
    _ => true,
  };

  /// Still without an envelope, and not left out (R31, R32).
  bool get isToCheck => isPlaceable && envelopeId == null && !leftOut;

  /// Without an envelope and left out: "Ignore the rest" (spec 0016, R1,
  /// R4). It counts in no envelope.
  bool get isNotCounted => isPlaceable && envelopeId == null && leftOut;

  /// What it adds to its envelope's spending: positive for a debit,
  /// negative for a credit (R16).
  Money get spending => -line.amount;

  /// Counted in its envelope's proposed amount (R21).
  bool get counts => isPlaceable && envelopeId != null && !leftOut;

  ImportEntry copyWith({
    String? envelopeId,
    bool clearEnvelope = false,
    PlacementSource? source,
    bool? guess,
    bool? leftOut,
    bool? ignored,
    bool? looksYearly,
  }) => ImportEntry(
    line: line,
    payee: payee,
    payeeKey: payeeKey,
    labelWords: _labelWords,
    kind: kind,
    envelopeId: clearEnvelope ? null : envelopeId ?? this.envelopeId,
    source: source ?? this.source,
    guess: guess ?? this.guess,
    leftOut: leftOut ?? this.leftOut,
    ignored: ignored ?? this.ignored,
    looksYearly: looksYearly ?? this.looksYearly,
  );

  /// True when its payee key, or else its label's words, hold one of
  /// [keywords] as whole words (spec 0016, R13). [keywords] are normalized.
  bool holdsAny(Iterable<String> keywords) =>
      keywords.any((k) => keyHolds(payeeKey, k)) ||
      keywords.any((k) => keyHolds(labelWords, k));
}

/// The icon of the Withdrawals envelope (R15): it is recognised by it,
/// whatever its name.
const withdrawalsIcon = 'cash';

/// The icon of the Gifts envelope (spec 0016, R22): its lines start left
/// out of the calculation.
const giftsIcon = 'gifts';

/// The id given to the Withdrawals envelope the import proposes to create
/// when the budget has none (R15). The app replaces it with a real id when
/// it applies the import.
const newWithdrawalsEnvelopeId = 'import:new-withdrawals';

/// The ids given to the envelopes of spec 0010, R10 and spec 0016, R19 the
/// import proposes to create when the budget has none, like
/// [newWithdrawalsEnvelopeId].
const newTaxesEnvelopeId = 'import:new-taxes';
const newLoansEnvelopeId = 'import:new-loans';
const newInsuranceEnvelopeId = 'import:new-insurance';
const newBankFeesEnvelopeId = 'import:new-bank-fees';
const newCarEnvelopeId = 'import:new-car';
const newHomeEnvelopeId = 'import:new-home';
const newClothingEnvelopeId = 'import:new-clothing';
const newChildrenEnvelopeId = 'import:new-children';
const newPetsEnvelopeId = 'import:new-pets';
const newHolidaysEnvelopeId = 'import:new-holidays';
const newGiftsEnvelopeId = 'import:new-gifts';

/// The envelopes the import creates when lines go there and the budget
/// has none (spec 0009, R15; spec 0010, R10; spec 0016, R19): their id
/// before they exist, to the icon they are found by. In the order they are
/// proposed (spec 0016, R20).
const newImportEnvelopes = {
  newTaxesEnvelopeId: 'taxes',
  newLoansEnvelopeId: 'loans',
  newInsuranceEnvelopeId: 'insurance',
  newBankFeesEnvelopeId: 'bankFees',
  newCarEnvelopeId: 'car',
  newHomeEnvelopeId: 'furniture',
  newClothingEnvelopeId: 'clothes',
  newChildrenEnvelopeId: 'children',
  newPetsEnvelopeId: 'pets',
  newHolidaysEnvelopeId: 'holidays',
  newGiftsEnvelopeId: giftsIcon,
  newWithdrawalsEnvelopeId: withdrawalsIcon,
};

/// True when [envelopeId] is one the import proposes to create.
bool isNewImportEnvelope(String? envelopeId) =>
    newImportEnvelopes.containsKey(envelopeId);

/// The envelopes the import can create whose icon no envelope of
/// [envelopes] not archived has, in the order of spec 0016, R20,
/// Withdrawals last: those the import's sheets offer after the budget's,
/// or step 3's, envelopes (spec 0017, R1). An envelope of [envelopes]
/// whose id is one of them (listed in step 3) is not repeated.
List<String> importEnvelopesMissingFrom(List<Envelope> envelopes) {
  final active = [
    for (final envelope in envelopes)
      if (envelope.archivedOn == null) envelope,
  ];
  final ids = {for (final envelope in active) envelope.id};
  final icons = {for (final envelope in active) envelope.icon};
  return [
    for (final MapEntry(key: id, value: icon) in newImportEnvelopes.entries)
      if (!ids.contains(id) && !icons.contains(icon)) id,
  ];
}

/// The id of the Gifts envelope among [envelopes]: the first one not
/// archived with [giftsIcon], or the one the import creates (spec 0016,
/// R19, R22).
String giftsEnvelopeIdIn(List<Envelope> envelopes) =>
    _activeInOrder(envelopes)
        .where((e) => e.icon == giftsIcon)
        .firstOrNull
        ?.id ??
    newGiftsEnvelopeId;

/// The envelopes the import's line and payee sheets offer, as ids, in
/// order (spec 0017, R1, R2): the envelopes of [listed] not archived, in
/// the order given (the budget's, or step 3's), then the envelopes the
/// import can create that they lack ([importEnvelopesMissingFrom]). Those
/// [used] come first; the others follow, under "No amount", in the same
/// order.
({List<String> used, List<String> notUsed}) importEnvelopeChoices(
  List<Envelope> listed, {
  required bool Function(String id) used,
}) {
  final all = [
    for (final envelope in listed)
      if (envelope.archivedOn == null) envelope.id,
    ...importEnvelopesMissingFrom(listed),
  ];
  return (
    used: [
      for (final id in all)
        if (used(id)) id,
    ],
    notUsed: [
      for (final id in all)
        if (!used(id)) id,
    ],
  );
}

/// One row of the built-in placement table (R17).
final class PlacementKeywords {
  const PlacementKeywords({
    required this.icon,
    required this.keywords,
    this.guesses = const [],
    this.bankCategories = const [],
    this.newEnvelopeId,
    this.directDebitsOnly = const {},
    this.cardsOnly = const {},
  });

  /// The icon of the template envelope it points to (spec 0003, R4), or of
  /// the envelope the import creates (spec 0010, R10).
  final String icon;

  /// For the envelopes of spec 0010, R10 and spec 0016, R19: the id of the
  /// one the import proposes to create when the budget has none. Null for a
  /// template envelope, which is skipped when the budget has none.
  final String? newEnvelopeId;

  /// Matched as whole words of the payee key, then of the label's words
  /// (spec 0016, R11, R12). Written as they are matched: upper case, no
  /// accents, a space for every character that is not a letter.
  final List<String> keywords;

  /// The same, but the envelope is only a guess (R18).
  final List<String> guesses;

  /// Matched at the start of the bank's category, then of its parent.
  final List<String> bankCategories;

  /// Keywords of [keywords] or [guesses] that match direct debits only,
  /// and those that match the other lines only (spec 0016, R16).
  final Set<String> directDebitsOnly;
  final Set<String> cardsOnly;

  /// Whether [keyword] of this row applies to a line that is a direct
  /// debit or not.
  bool applies(String keyword, {required bool directDebit}) => directDebit
      ? !cardsOnly.contains(keyword)
      : !directDebitsOnly.contains(keyword);
}

/// The table of spec 0016, R17, in its order. Which row wins when several
/// match is R15's priority (see [place]).
const placementTable = [
  PlacementKeywords(
    icon: 'home',
    keywords: ['LOYER', 'FONCIA', 'NEXITY', 'CITYA', 'ORPI', 'OPH', 'HLM'],
    bankCategories: ['Loyer'],
  ),
  PlacementKeywords(
    icon: 'groceries',
    keywords: [
      'CARREFOUR MARKET',
      'CARREFOUR CITY',
      'LIDL',
      'ALDI',
      'MONOPRIX',
      'FRANPRIX',
      'INTERMARCHE',
      'SUPER U',
      'PICARD',
      'GRAND FRAIS',
      'BIOCOOP',
      'NATURALIA',
    ],
    guesses: ['CARREFOUR', 'LECLERC', 'AUCHAN', 'CASINO', 'CORA', 'HYPER U'],
    bankCategories: ['Alimentation', 'Supermarché'],
  ),
  PlacementKeywords(
    icon: 'transport',
    keywords: [
      'SNCF',
      'RATP',
      'NAVIGO',
      'OUIGO',
      'TRAINLINE',
      'UBER',
      'BOLT',
      'HEETCH',
      'BLABLACAR',
    ],
    bankCategories: ['Transports'],
  ),
  PlacementKeywords(
    icon: 'energy',
    keywords: ['EDF', 'ENGIE', 'ENI', 'EKWATEUR', 'VEOLIA', 'SUEZ'],
    guesses: ['TOTALENERGIES'],
    directDebitsOnly: {'ENI', 'TOTALENERGIES'},
    bankCategories: ['Énergie', 'Eau'],
  ),
  PlacementKeywords(
    icon: 'internet',
    keywords: [
      'ORANGE',
      'SFR',
      'BOUYGUES TELECOM',
      'FREE MOBILE',
      'FREE TELECOM',
      'SOSH',
      'RED BY SFR',
    ],
    bankCategories: ['Téléphone', 'Téléphonie', 'Internet'],
  ),
  PlacementKeywords(
    icon: 'subscriptions',
    keywords: subscriptionKeywords,
    guesses: ['APPLE COM', 'GOOGLE'],
    bankCategories: ['Abonnements'],
  ),
  PlacementKeywords(
    icon: 'health',
    keywords: healthKeywords,
    guesses: ['MALAKOFF', 'AG R', 'LABORATOIRE'],
    bankCategories: ['Santé'],
  ),
  PlacementKeywords(
    icon: 'outings',
    keywords: [
      'RESTAURANT',
      'BRASSERIE',
      'PRET A MANGER',
      'CINEMA',
      'UGC',
      'PATHE',
      'DELIVEROO',
      'UBER EATS',
      'MCDONALD',
      'BURGER KING',
    ],
    bankCategories: ['Restaurants', 'Loisirs'],
  ),
  PlacementKeywords(
    icon: 'savings',
    keywords: [],
    guesses: ['LIVRET A', 'LDDS', 'LEP', 'PEL', 'ASSURANCE VIE'],
    bankCategories: ['Épargne'],
  ),
  // Spec 0010, R10 and spec 0016, R19: envelopes the import creates when
  // lines go there.
  PlacementKeywords(
    icon: 'taxes',
    keywords: [
      'DGFIP',
      'DRFIP',
      'DDFIP',
      'FINANCES PUBLIQUES',
      'IMPOT',
      'IMPOTS',
      'TRESOR PUBLIC',
      'TAXE FONCIERE',
      'TAXE HABITATION',
    ],
    bankCategories: ['Impôts', 'Taxes'],
    newEnvelopeId: newTaxesEnvelopeId,
  ),
  PlacementKeywords(
    icon: 'loans',
    keywords: loanKeywords,
    bankCategories: ['Crédits', 'Emprunts', 'Prêts'],
    newEnvelopeId: newLoansEnvelopeId,
  ),
  PlacementKeywords(
    icon: 'insurance',
    keywords: insurerKeywords,
    guesses: ['ASSURANCE', 'ASSURANCES'],
    // "Assurance" also matches "Assurances", and BoursoBank's "Assurance
    // habitation et RC", whose parent "Logement" is not Rent.
    bankCategories: ['Assurance'],
    newEnvelopeId: newInsuranceEnvelopeId,
  ),
  PlacementKeywords(
    icon: 'bankFees',
    // Several words each: Grand Frais, a grocer, is not bank fees.
    keywords: [
      'F COTIS',
      'COTIS CARTE',
      'FRAIS TENUE',
      'FRAIS BANCAIRES',
      'COMMISSION INTERVENTION',
      'AGIOS',
      'INTERETS DEBITEURS',
    ],
    bankCategories: ['Frais bancaires'],
    newEnvelopeId: newBankFeesEnvelopeId,
  ),
  PlacementKeywords(
    icon: 'car',
    keywords: [
      // Fuel.
      'ESSO',
      'SHELL',
      'AVIA',
      'TOTAL ACCESS',
      'TOTALENERGIES',
      'ENI',
      'DYNEFF',
      'CARBURANT',
      'CARBURANTS',
      'STATION SERVICE',
      'CARREFOUR STATION',
      'LECLERC STATION',
      'STATION LECLERC',
      'INTERMARCHE STATION',
      'STATION INTERMARCHE',
      'STATION U',
      'AUCHAN CARBURANT',
      // Electric charging.
      'IONITY',
      'FASTNED',
      'IZIVIA',
      'CHARGEMAP',
      // Tolls.
      'PEAGE',
      'APRR',
      'SANEF',
      'VINCI AUTOROUTES',
      'AUTOROUTES',
      'COFIROUTE',
      'ASF',
      'ESCOTA',
      'ULYS',
      'BIP GO',
      // Parking.
      'PARKING',
      'STATIONNEMENT',
      'INDIGO',
      'SAEMES',
      'EFFIA',
      'ONEPARK',
      'ZENPARK',
      'PAYBYPHONE',
      'FLOWBIRD',
      'EASYPARK',
      // Garage and tyres.
      'NORAUTO',
      'FEU VERT',
      'SPEEDY',
      'MIDAS',
      'POINT S',
      'EUROMASTER',
      'VULCO',
      'CARGLASS',
      'FRANCE PARE BRISE',
      'ROADY',
      'AUTOBACS',
      'ELEPHANT BLEU',
      // Roadworthiness test.
      'CONTROLE TECHNIQUE',
      'DEKRA',
      'AUTOSUR',
      'SECURITEST',
      // Other.
      'AUTO ECOLE',
      'ANTAI',
    ],
    guesses: ['BP', 'AREA'],
    // Spec 0016, R16: by direct debit, they sell electricity or gas.
    cardsOnly: {'TOTALENERGIES', 'ENI'},
    bankCategories: [
      'Carburant',
      'Péage',
      'Parking',
      'Stationnement',
      'Entretien véhicule',
      'Auto',
    ],
    newEnvelopeId: newCarEnvelopeId,
  ),
  PlacementKeywords(
    icon: 'furniture',
    keywords: [
      'LEROY MERLIN',
      'CASTORAMA',
      'BRICO DEPOT',
      'BRICOMARCHE',
      'BRICORAMA',
      'MR BRICOLAGE',
      'WELDOM',
      'LAPEYRE',
      'POINT P',
      'IKEA',
      'CONFORAMA',
      'MAISONS DU MONDE',
      'ALINEA',
      'DARTY',
      'JARDILAND',
      'BOTANIC',
    ],
    guesses: ['BUT', 'BOULANGER', 'GIFI', 'TRUFFAUT'],
    bankCategories: [
      'Bricolage',
      'Jardin',
      'Ameublement',
      'Mobilier',
      'Électroménager',
      'Équipement de la maison',
    ],
    newEnvelopeId: newHomeEnvelopeId,
  ),
  PlacementKeywords(
    icon: 'clothes',
    keywords: [
      'KIABI',
      'ZARA',
      'UNIQLO',
      'CELIO',
      'JULES',
      'PRIMARK',
      'BERSHKA',
      'PULL BEAR',
      'PROMOD',
      'CAMAIEU',
      'ETAM',
      'JENNYFER',
      'BRICE',
      'GEMO',
      'ZALANDO',
      'SHEIN',
      'ERAM',
      'COURIR',
      'FOOT LOCKER',
      'SAN MARINA',
    ],
    guesses: ['H M', 'MANGO', 'LA HALLE', 'VINTED'],
    bankCategories: ['Vêtements', 'Habillement', 'Chaussures'],
    newEnvelopeId: newClothingEnvelopeId,
  ),
  PlacementKeywords(
    icon: 'children',
    keywords: [
      'CRECHE',
      'PAJEMPLOI',
      'ASSISTANTE MATERNELLE',
      'CANTINE',
      'RESTAURATION SCOLAIRE',
      'PERISCOLAIRE',
      'GARDERIE',
      'CENTRE DE LOISIRS',
      'OKAIDI',
      'OBAIBI',
      'VERTBAUDET',
      'SERGENT MAJOR',
      'DU PAREIL AU MEME',
      'JACADI',
      'AUBERT',
    ],
    guesses: ['ECOLE'],
    bankCategories: ['Enfants', "Garde d'enfants", 'Scolarité', 'Crèche'],
    newEnvelopeId: newChildrenEnvelopeId,
  ),
  PlacementKeywords(
    icon: 'pets',
    keywords: [
      'VETERINAIRE',
      'ANIMALERIE',
      'ANIMALIS',
      'MAXI ZOO',
      'ZOOPLUS',
      'BITIBA',
      'WANIMO',
      'TOM CO',
    ],
    bankCategories: ['Animaux'],
    newEnvelopeId: newPetsEnvelopeId,
  ),
  PlacementKeywords(
    icon: 'holidays',
    keywords: [
      'AIRBNB',
      'BOOKING',
      'EXPEDIA',
      'ABRITEL',
      'OPODO',
      'LASTMINUTE',
      'VVF',
      'PIERRE ET VACANCES',
      'CENTER PARCS',
      'BELAMBRA',
      'ODALYS',
      'CLUB MED',
      'GITES DE FRANCE',
      'AIR FRANCE',
      'EASYJET',
      'RYANAIR',
      'TRANSAVIA',
      'VOLOTEA',
      'VUELING',
      'ACCOR',
      'IBIS',
      'NOVOTEL',
      'CAMPANILE',
      'KYRIAD',
    ],
    guesses: ['HOTEL', 'CAMPING', 'MERCURE', 'ESF'],
    bankCategories: ['Voyages', 'Vacances', 'Hôtel', 'Hébergement'],
    newEnvelopeId: newHolidaysEnvelopeId,
  ),
  PlacementKeywords(
    icon: giftsIcon,
    keywords: [
      'CADEAU',
      'CADEAUX',
      'FLEURISTE',
      'INTERFLORA',
      'MONCEAU FLEURS',
      'SMARTBOX',
      'WONDERBOX',
      'LEETCHI',
    ],
    guesses: [
      'KING JOUET',
      'JOUECLUB',
      'LA GRANDE RECRE',
      'PICWICTOYS',
      'TOYS R US',
      'NATURE ET DECOUVERTES',
      'AQUARELLE',
    ],
    bankCategories: ['Cadeaux'],
    newEnvelopeId: newGiftsEnvelopeId,
  ),
];

/// The sure keywords of Subscriptions. A line holding one is recurring
/// from one line (spec 0009, R25), and its recurring payment is a
/// subscription (spec 0016, R8).
const subscriptionKeywords = [
  'NETFLIX',
  'SPOTIFY',
  'DEEZER',
  'DISNEY PLUS',
  'CANAL',
  'AMAZON PRIME',
  'PRIME VIDEO',
  'AMZN PRIME',
  'YOUTUBE',
];

/// The sure keywords of Health. A credit holding one is a health refund,
/// never a salary (spec 0016, R26, R27).
const healthKeywords = [
  'PHARMACIE',
  'DOCTOLIB',
  'CPAM',
  'AMELI',
  'MUTUELLE',
  'DENTISTE',
  'OPTIC',
  'OPTICIEN',
  'AFFLELOU',
  'KRYS',
  'MEDECIN',
  'CENTRE MEDICAL',
  'CABINET MEDICAL',
  'KINESITHERAPEUTE',
  'ORTHODONTISTE',
  'MGEN',
  'AESIO',
  'MALAKOFF HUMANIS',
  'ALAN SA',
  'ALAN INSURANCE',
  'REMBT SOINS',
  'REMB SOINS',
  'REMBOURSEMENT SOINS',
  'PRESTATIONS SANTE',
  'FRAIS DE SANTE',
];

/// The keywords of Loans and credits (spec 0010, R10). A card payment to
/// one of them looks like a recurring payment too (R13).
const loanKeywords = [
  'ECH PRET',
  'PRET IMMO',
  'CREDIT IMMO',
  'COFIDIS',
  'CETELEM',
  'SOFINCO',
  'FLOA',
  'ONEY',
  'FRANFINANCE',
];

/// The insurers of Insurance (spec 0010, R10; spec 0016, R17). A card
/// payment to one of them looks like a recurring payment too (R13); the
/// guesses ASSURANCE and ASSURANCES do not make one.
const insurerKeywords = [
  'MAIF',
  'MACIF',
  'MATMUT',
  'AXA',
  'ALLIANZ',
  'GROUPAMA',
  'GMF',
  'MAAF',
  'DIRECT ASSURANCE',
  'ACM',
  'ASSURANCES DU CREDIT MUTUEL',
  'LUKO',
  'GENERALI',
  'MMA',
  'PACIFICA',
  'SOGESSUR',
  'BPCE ASSURANCES',
  'BPCE IARD',
  'CARDIF',
  'SWISS LIFE',
  'SWISSLIFE',
  'HISCOX',
  'LEOCARE',
  'LOVYS',
  'ABEILLE IARD',
  'ABEILLE VIE',
  'ABEILLE ASSURANCES',
  'AVIVA',
  'AMV',
];

/// The words of a yearly payment (spec 0016, R30), and those of a monthly
/// one, which win over them.
const yearlyWords = [
  'TAXE FONCIERE',
  'TAXE HABITATION',
  'ANNUEL',
  'ANNUELLE',
  'ANNUAL',
  'YEARLY',
  'COTISATION ANNUELLE',
  'ABONNEMENT ANNUEL',
];
const monthlyWords = [
  'MENSUEL',
  'MENSUELLE',
  'MENSUALITE',
  'MENSUALISATION',
  'MONTHLY',
];

/// The words of a sick-leave allowance, a salary even from a health
/// insurer (spec 0016, R27).
const sickLeaveWords = ['INDEMNITES JOURNALIERES', 'IND JOURNALIERES', 'IJSS'];

/// [words] normalized like keys, for [keyHolds].
List<String> normalizedKeywords(Iterable<String> words) => [
  for (final word in words) normalizeKey(word),
];

/// The envelopes of [envelopes] not archived, in their order.
List<Envelope> _activeInOrder(List<Envelope> envelopes) => [
  for (final envelope in envelopes)
    if (envelope.archivedOn == null) envelope,
]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

/// Reads the lines of the files and proposes what each one is and where
/// it goes (R10 to R20). [envelopes] are the budget's (or, for the quick
/// start, the template envelopes about to be created); [rules] the saved
/// payee rules. Pure: the same inputs give the same entries.
///
/// Lines placed in Gifts start left out of the calculation (spec 0016,
/// R22), and so does a yearly payment seen once that has an envelope (R30,
/// R33).
List<ImportEntry> analyzeImportLines(
  List<ImportLine> lines, {
  required List<Envelope> envelopes,
  List<PayeeRule> rules = const [],
}) {
  final keys = [for (final line in lines) payeeKeyOf(line.label)];
  final words = [for (final line in lines) labelWordsOf(line.label)];
  final repeatedSalaries = _repeatedSalaryKeys(lines, keys);
  final active = _activeInOrder(envelopes);
  final withdrawals = active
      .where((e) => e.icon == withdrawalsIcon)
      .firstOrNull;
  final gifts = giftsEnvelopeIdIn(envelopes);

  final entries = [
    for (final (i, line) in lines.indexed)
      _entry(
        line,
        keys[i],
        words[i],
        _kind(line, keys[i], words[i], repeatedSalaries),
        active: active,
        all: envelopes,
        rules: rules,
        withdrawalsId: withdrawals?.id ?? newWithdrawalsEnvelopeId,
      ),
  ];

  String? iconOf(String? id) => id == null
      ? null
      : active.where((e) => e.id == id).firstOrNull?.icon ??
            newImportEnvelopes[id];
  final expensesByKey = <String, int>{};
  for (final entry in entries) {
    if (entry.kind != ImportLineKind.expense || entry.payeeKey.isEmpty) {
      continue;
    }
    expensesByKey.update(entry.payeeKey, (n) => n + 1, ifAbsent: () => 1);
  }
  return [
    for (final entry in entries)
      if (expensesByKey[entry.payeeKey] == 1 &&
          entry.kind == ImportLineKind.expense &&
          looksYearly(entry, envelopeIcon: iconOf(entry.envelopeId)))
        entry.copyWith(
          looksYearly: true,
          leftOut: entry.envelopeId != null || entry.leftOut,
        )
      else if (entry.envelopeId != null && entry.envelopeId == gifts)
        entry.copyWith(leftOut: true)
      else
        entry,
  ];
}

/// Whether the expense [entry], the only one of its payee in the files, is
/// a yearly payment (spec 0016, R30): a yearly word, or Insurance from 150,
/// or Subscriptions from 50 of the currency's major unit; never with a
/// monthly word. [envelopeIcon] is the icon of its envelope.
bool looksYearly(ImportEntry entry, {String? envelopeIcon}) {
  if (entry.holdsAny(_monthlyWords)) return false;
  if (entry.holdsAny(_yearlyWords)) return true;
  final amount = entry.spending;
  final major = amount.currency.minorPerMajor;
  return switch (envelopeIcon) {
    'insurance' => amount.minor >= 150 * major,
    'subscriptions' => amount.minor >= 50 * major,
    _ => false,
  };
}

final _yearlyWords = normalizedKeywords(yearlyWords);
final _monthlyWords = normalizedKeywords(monthlyWords);
final _healthWords = normalizedKeywords(healthKeywords);
final _sickLeaveWords = normalizedKeywords(sickLeaveWords);

ImportEntry _entry(
  ImportLine line,
  String key,
  String words,
  ImportLineKind kind, {
  required List<Envelope> active,
  required List<Envelope> all,
  required List<PayeeRule> rules,
  required String withdrawalsId,
}) {
  final entry = ImportEntry(
    line: line,
    payee: payeeOf(line.label, merchant: line.merchant),
    payeeKey: key,
    labelWords: words,
    kind: kind,
    ignored:
        kind == ImportLineKind.cardTotal || kind == ImportLineKind.ownTransfer,
  );
  return switch (kind) {
    ImportLineKind.salary ||
    ImportLineKind.cardTotal ||
    ImportLineKind.ownTransfer => entry,
    ImportLineKind.withdrawal => entry.copyWith(
      envelopeId: withdrawalsId,
      source: PlacementSource.withdrawals,
    ),
    ImportLineKind.expense || ImportLineKind.refund => place(
      entry,
      active: active,
      all: all,
      rules: rules,
    ),
  };
}

/// The table's keywords, normalized once.
final _normalizedTable = [
  for (final row in placementTable)
    (
      sure: [for (final k in row.keywords) (k, normalizeKey(k))],
      guesses: [for (final k in row.guesses) (k, normalizeKey(k))],
    ),
];

/// The row of [placementTable] whose keywords [text] holds, by R15's
/// priority: a sure keyword beats a guess, then the longest keyword, then
/// the first row. A guess when the keyword is one, or when keywords of two
/// rows match (R18). Rows [skip] says have no envelope are left out.
({int row, bool guess})? _matchRow(
  String text, {
  required bool directDebit,
  required bool Function(int row) skip,
}) {
  if (text.isEmpty) return null;
  ({int row, bool sure, int length})? best;
  final rows = <int>{};
  for (final (i, row) in placementTable.indexed) {
    if (skip(i)) continue;
    final words = _normalizedTable[i];
    for (final (sure, list) in [(true, words.sure), (false, words.guesses)]) {
      for (final (keyword, normalized) in list) {
        if (!row.applies(keyword, directDebit: directDebit) ||
            !keyHolds(text, normalized)) {
          continue;
        }
        rows.add(i);
        final candidate = (row: i, sure: sure, length: normalized.length);
        if (best == null ||
            (candidate.sure && !best.sure) ||
            (candidate.sure == best.sure && candidate.length > best.length)) {
          best = candidate;
        }
      }
    }
  }
  if (best == null) return null;
  return (row: best.row, guess: !best.sure || rows.length > 1);
}

/// Places [entry] by R17: a payee rule, a built-in keyword in the payee
/// key then in the label's words (spec 0016, R11), the bank's category,
/// or nothing (to check). [active] are the envelopes not archived, in
/// their order; [all] include the archived ones.
ImportEntry place(
  ImportEntry entry, {
  required List<Envelope> active,
  required List<Envelope> all,
  List<PayeeRule> rules = const [],
}) {
  final key = entry.payeeKey;

  // 1. A payee rule, the longest when several apply (R17). One pointing
  // to an archived or deleted envelope makes the line to check (R20).
  PayeeRule? rule;
  for (final candidate in rules) {
    if (!keyHolds(key, normalizeKey(candidate.payeeKey))) continue;
    if (rule == null || candidate.payeeKey.length > rule.payeeKey.length) {
      rule = candidate;
    }
  }
  if (rule != null) {
    final target = rule.envelopeId;
    if (active.any((e) => e.id == target)) {
      return entry.copyWith(envelopeId: target, source: PlacementSource.rule);
    }
    return entry;
  }

  // 2. A built-in keyword, to a template envelope found by its icon, or
  // to an envelope the import creates (spec 0010, R10; spec 0016, R19):
  // in the payee key, then in the label's words (spec 0016, R11).
  String? envelopeOf(PlacementKeywords row) =>
      active.where((e) => e.icon == row.icon).firstOrNull?.id ??
      row.newEnvelopeId;
  final envelopes = [for (final row in placementTable) envelopeOf(row)];
  final directDebit = isDirectDebit(entry.line);
  final match =
      _matchRow(
        key,
        directDebit: directDebit,
        skip: (i) => envelopes[i] == null,
      ) ??
      _matchRow(
        entry.labelWords,
        directDebit: directDebit,
        skip: (i) => envelopes[i] == null,
      );
  if (match != null) {
    return entry.copyWith(
      envelopeId: envelopes[match.row],
      source: PlacementSource.keyword,
      guess: match.guess,
    );
  }

  // 3. The bank's own category, then its parent: always a guess (R18).
  for (final category in [entry.line.category, entry.line.parentCategory]) {
    final name = normalizeKey(category ?? '');
    if (name.isEmpty || name.startsWith('NON CATEGORISE')) continue;
    for (final (i, row) in placementTable.indexed) {
      if (!row.bankCategories.any((c) => name.startsWith(normalizeKey(c)))) {
        continue;
      }
      final envelope = envelopes[i];
      if (envelope == null) continue;
      return entry.copyWith(
        envelopeId: envelope,
        source: PlacementSource.bankCategory,
        guess: true,
      );
    }
  }

  // 4. To check.
  return entry;
}

/// A direct debit (spec 0009, R25's definition): "PRLV SEPA",
/// "PRELEVEMENT", or OFX `DIRECTDEBIT`.
bool isDirectDebit(ImportLine line) =>
    line.bankType?.toUpperCase() == 'DIRECTDEBIT' ||
    RegExp(r'^(PRLV|PRELEVEMENT)\b')
        .hasMatch(foldText(line.label).toUpperCase());

bool _holdsAny(String folded, List<String> words) =>
    words.any((w) => RegExp('(?<![A-Z])$w(?![A-Z])').hasMatch(folded));

/// The kinds of R13, in its order, with two exceptions: a credit holding
/// a Health word is a refund before anything else, unless it is a
/// sick-leave allowance, a salary (spec 0016, R26, R27); and a transfer to
/// the person's own accounts is recognised by its words before a salary is
/// recognised by repetition, so a monthly transfer from savings is not
/// taken for a salary.
ImportLineKind _kind(
  ImportLine line,
  String key,
  String words,
  Set<String> repeatedSalaries,
) {
  final folded = foldText(line.label).toUpperCase();
  final credit = line.amount.isPositive;
  bool holds(List<String> keywords) =>
      keywords.any((k) => keyHolds(key, k) || keyHolds(words, k));
  final sickLeave = holds(_sickLeaveWords);
  if (credit && !sickLeave && holds(_healthWords)) {
    return ImportLineKind.refund;
  }
  if (credit &&
      (sickLeave ||
          _holdsAny(folded, const [
            'SALAIRE',
            'PAIE',
            'REMUNERATION',
            'TRAITEMENT',
            'FRANCE TRAVAIL',
            'POLE EMPLOI',
          ]))) {
    return ImportLineKind.salary;
  }
  if (!credit &&
      (line.bankType?.toUpperCase() == 'ATM' ||
          _holdsAny(folded, const ['RETRAIT DAB', 'RETRAIT']))) {
    return ImportLineKind.withdrawal;
  }
  if (isCardTotal(folded)) return ImportLineKind.cardTotal;
  if (_holdsAny(folded, const [
        'VIREMENT INTERNE',
        'VIR INTERNE',
        'TRANSFERT ENTRE COMPTES',
      ]) ||
      RegExp(r'\bVIR\b.*\bVERS CPT\b').hasMatch(folded)) {
    return ImportLineKind.ownTransfer;
  }
  if (credit && repeatedSalaries.contains(key)) return ImportLineKind.salary;
  return credit ? ImportLineKind.refund : ImportLineKind.expense;
}

/// The monthly total of a deferred-debit card (R13), on a folded
/// upper-case label.
bool isCardTotal(String folded) => _holdsAny(folded, const [
  'FACTURE CARTE',
  'RELEVE DIFFERE',
  'DEPENSES CARTE',
]);

/// A card payment, for the deferred-debit hint (R14).
bool isCardPayment(String label) {
  final folded = foldText(label).toUpperCase();
  return !isCardTotal(folded) &&
      RegExp(r'(?<![A-Z])(CARTE|CB|PAIEMENT CB|PAIEMENT PSC)(?![A-Z])|CB\*')
          .hasMatch(folded);
}

/// Payee keys of credits found at least twice, 25 to 35 days apart, within
/// 10 % of each other and over 500 of the currency's major unit (R13).
Set<String> _repeatedSalaryKeys(List<ImportLine> lines, List<String> keys) {
  final byKey = <String, List<ImportLine>>{};
  for (final (i, line) in lines.indexed) {
    if (!line.amount.isPositive || keys[i].isEmpty) continue;
    final threshold = 500 * line.amount.currency.minorPerMajor;
    if (line.amount.minor <= threshold) continue;
    (byKey[keys[i]] ??= []).add(line);
  }
  return {
    for (final MapEntry(:key, :value) in byKey.entries)
      if (hasMonthlyPair(value)) key,
  };
}

/// True when two of [lines] are 25 to 35 days apart with amounts within
/// 10 % of each other.
bool hasMonthlyPair(List<ImportLine> lines) {
  for (var i = 0; i < lines.length; i++) {
    for (var j = i + 1; j < lines.length; j++) {
      final days = lines[i].date.daysUntil(lines[j].date).abs();
      if (days >= 25 &&
          days <= 35 &&
          withinTenPercent(lines[i].amount, lines[j].amount)) {
        return true;
      }
    }
  }
  return false;
}

/// True when [a] and [b] differ by at most 10 % of the larger one.
bool withinTenPercent(Money a, Money b) {
  final x = a.minor.abs();
  final y = b.minor.abs();
  final larger = x > y ? x : y;
  return (x - y).abs() * 10 <= larger;
}
