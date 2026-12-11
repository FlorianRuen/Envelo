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
    this.envelopeId,
    this.source = PlacementSource.none,
    this.guess = false,
    this.leftOut = false,
    this.ignored = false,
  });

  final ImportLine line;

  /// Shown (R10, R11).
  final String payee;

  /// Matched (R12).
  final String payeeKey;

  final ImportLineKind kind;

  /// The envelope it counts in; null when it is to check, a salary, or
  /// ignored.
  final String? envelopeId;
  final PlacementSource source;

  /// Placed by a guess, not confirmed yet (R18).
  final bool guess;

  /// Left out of the calculation by the person (R23).
  final bool leftOut;

  /// In the Ignored group, unticked (R14). Card totals and own transfers
  /// start ignored; ticking one back makes it an expense to place.
  final bool ignored;

  /// Whether the line is placed in envelopes at all: expenses, refunds,
  /// withdrawals, and the ignored kinds ticked back.
  bool get isPlaceable => switch (kind) {
    ImportLineKind.salary => false,
    ImportLineKind.cardTotal || ImportLineKind.ownTransfer => !ignored,
    _ => true,
  };

  /// Still without an envelope, and not left out (R31, R32).
  bool get isToCheck => isPlaceable && envelopeId == null && !leftOut;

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
  }) => ImportEntry(
    line: line,
    payee: payee,
    payeeKey: payeeKey,
    kind: kind,
    envelopeId: clearEnvelope ? null : envelopeId ?? this.envelopeId,
    source: source ?? this.source,
    guess: guess ?? this.guess,
    leftOut: leftOut ?? this.leftOut,
    ignored: ignored ?? this.ignored,
  );
}

/// The icon of the Withdrawals envelope (R15): it is recognised by it,
/// whatever its name.
const withdrawalsIcon = 'cash';

/// The id given to the Withdrawals envelope the import proposes to create
/// when the budget has none (R15). The app replaces it with a real id when
/// it applies the import.
const newWithdrawalsEnvelopeId = 'import:new-withdrawals';

/// One row of the built-in placement table (R17).
final class PlacementKeywords {
  const PlacementKeywords({
    required this.icon,
    required this.keywords,
    this.guesses = const [],
    this.bankCategories = const [],
  });

  /// The icon of the template envelope it points to (spec 0003, R4).
  final String icon;

  /// Matched as whole words of the payee key.
  final List<String> keywords;

  /// The same, but the envelope is only a guess (R18).
  final List<String> guesses;

  /// Matched at the start of the bank's category, then of its parent.
  final List<String> bankCategories;
}

/// The table of R17, in its order: when keywords of two rows match, the
/// first row wins, as a guess.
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
      'TOTAL ACCESS',
      'ESSO',
      'SHELL',
      'AVIA',
      'UBER',
      'BLABLACAR',
      'PEAGE',
      'APRR',
      'SANEF',
    ],
    bankCategories: ['Transports', 'Carburant'],
  ),
  PlacementKeywords(
    icon: 'energy',
    keywords: ['EDF', 'ENGIE', 'ENI', 'EKWATEUR', 'VEOLIA', 'SUEZ'],
    guesses: ['TOTALENERGIES'],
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
    keywords: [
      'NETFLIX',
      'SPOTIFY',
      'DEEZER',
      'DISNEY PLUS',
      'CANAL',
      'AMAZON PRIME',
      'YOUTUBE',
    ],
    guesses: ['APPLE.COM', 'GOOGLE'],
    bankCategories: ['Abonnements'],
  ),
  PlacementKeywords(
    icon: 'health',
    keywords: [
      'PHARMACIE',
      'DOCTOLIB',
      'CPAM',
      'MUTUELLE',
      'DENTISTE',
      'OPTIC',
    ],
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
];

/// Reads the lines of the files and proposes what each one is and where
/// it goes (R10 to R20). [envelopes] are the budget's (or, for the quick
/// start, the template envelopes about to be created); [rules] the saved
/// payee rules. Pure: the same inputs give the same entries.
List<ImportEntry> analyzeImportLines(
  List<ImportLine> lines, {
  required List<Envelope> envelopes,
  List<PayeeRule> rules = const [],
}) {
  final keys = [for (final line in lines) payeeKeyOf(line.label)];
  final repeatedSalaries = _repeatedSalaryKeys(lines, keys);
  final active = [
    for (final envelope in envelopes)
      if (envelope.archivedOn == null) envelope,
  ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  final withdrawals = active
      .where((e) => e.icon == withdrawalsIcon)
      .firstOrNull;

  return [
    for (final (i, line) in lines.indexed)
      _entry(
        line,
        keys[i],
        _kind(line, keys[i], repeatedSalaries),
        active: active,
        all: envelopes,
        rules: rules,
        withdrawalsId: withdrawals?.id ?? newWithdrawalsEnvelopeId,
      ),
  ];
}

ImportEntry _entry(
  ImportLine line,
  String key,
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

/// Places [entry] by R17: a payee rule, a built-in keyword, the bank's
/// category, or nothing (to check). [active] are the envelopes not
/// archived, in their order; [all] include the archived ones.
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

  // 2. A built-in keyword, to a template envelope found by its icon.
  String? envelopeOf(String icon) =>
      active.where((e) => e.icon == icon).firstOrNull?.id;
  String? found;
  var guess = false;
  var rows = 0;
  for (final row in placementTable) {
    final sure = row.keywords.any((k) => keyHolds(key, normalizeKey(k)));
    final guessed = row.guesses.any((k) => keyHolds(key, normalizeKey(k)));
    if (!sure && !guessed) continue;
    final envelope = envelopeOf(row.icon);
    if (envelope == null) continue;
    rows++;
    if (found == null) {
      found = envelope;
      guess = !sure;
    }
  }
  if (found != null) {
    return entry.copyWith(
      envelopeId: found,
      source: PlacementSource.keyword,
      guess: guess || rows > 1,
    );
  }

  // 3. The bank's own category, then its parent: always a guess (R18).
  for (final category in [entry.line.category, entry.line.parentCategory]) {
    final name = normalizeKey(category ?? '');
    if (name.isEmpty || name.startsWith('NON CATEGORISE')) continue;
    for (final row in placementTable) {
      if (!row.bankCategories.any((c) => name.startsWith(normalizeKey(c)))) {
        continue;
      }
      final envelope = envelopeOf(row.icon);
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

bool _holdsAny(String folded, List<String> words) =>
    words.any((w) => RegExp('(?<![A-Z])$w(?![A-Z])').hasMatch(folded));

/// The kinds of R13, in its order, with one exception: a transfer to the
/// person's own accounts is recognised by its words before a salary is
/// recognised by repetition, so a monthly transfer from savings is not
/// taken for a salary.
ImportLineKind _kind(
  ImportLine line,
  String key,
  Set<String> repeatedSalaries,
) {
  final folded = foldText(line.label).toUpperCase();
  final credit = line.amount.isPositive;
  if (credit &&
      _holdsAny(folded, const [
        'SALAIRE',
        'PAIE',
        'REMUNERATION',
        'TRAITEMENT',
        'FRANCE TRAVAIL',
        'POLE EMPLOI',
      ])) {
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
