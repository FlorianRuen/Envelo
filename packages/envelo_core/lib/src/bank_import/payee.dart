/// The payee of a bank line (spec 0009, R10 to R12): who was paid, without
/// what changes from one month to the next.
library;

/// The payee shown for a bank [label] (R10), or the bank's own cleaned
/// [merchant] name when the file gives one (R11).
///
/// `CRV*CARREFOUR MARKET PARIS 02/11 CARTE X482` is "Carrefour Market
/// Paris"; `PRLV SEPA NETFLIX.COM ECH/051126 ID EMETTEUR/FR12ZZZ` is
/// "Netflix.com". When cleaning leaves nothing, the label is shown as it is.
String payeeOf(String label, {String? merchant}) {
  final cleanMerchant = merchant?.trim() ?? '';
  if (cleanMerchant.isNotEmpty) return cleanMerchant;
  final words = _clean(label.toUpperCase());
  if (words.isEmpty) return label.trim();
  return words.map(_titleCase).join(' ');
}

/// The payee key of a bank [label] (R12): the payee in upper case, without
/// accents, digits, punctuation and the words R10 removes. Built from the
/// first 32 characters of the label only, because some OFX files cut
/// `NAME` there: the CSV and the OFX of one account give the same keys.
///
/// Rules and matching use it: a rule saved for "CARREFOUR MARKET" places
/// every line whose key holds those words.
String payeeKeyOf(String label) {
  final start = label.length > 32 ? label.substring(0, 32) : label;
  return normalizeKey(_clean(foldText(start).toUpperCase()).join(' '));
}

/// The label's words (spec 0016, R11): the whole bank [label] cleaned as
/// for the payee shown (R10: operation words, card numbers, dates, SEPA
/// references and digits removed), normalized like a key, with no
/// 32-character cut. Built-in keywords are looked for there when the payee
/// key holds none.
///
/// `PRLV SEPA DIRECTION GENERALE DE SOLDE IMPOT 7740123456` has the key
/// "DIRECTION GENERALE DE" and the words "DIRECTION GENERALE DE SOLDE
/// IMPOT".
String labelWordsOf(String label) =>
    normalizeKey(_clean(foldText(label).toUpperCase()).join(' '));

/// [text] in upper case, accents removed, every run of characters that are
/// not letters turned into one space. Keywords are compared in this form.
String normalizeKey(String text) =>
    foldText(text).toUpperCase().replaceAll(RegExp(r'[^A-Z]+'), ' ').trim();

/// True when [key] holds [words] (a normalized key too) as whole words.
bool keyHolds(String key, String words) =>
    words.isNotEmpty && ' $key '.contains(' $words ');

/// [text] without accents: "Électricité" is "Electricite".
String foldText(String text) {
  const from = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿÀÂÄÁÃÅÇÉÈÊËÍÌÎÏÑÓÒÔÖÕÚÙÛÜÝŸ';
  const to = 'aaaaaaceeeeiiiinooooouuuuyyAAAAAACEEEEIIIINOOOOOUUUUYY';
  final buffer = StringBuffer();
  for (final rune in text.runes) {
    final char = String.fromCharCode(rune);
    final index = from.indexOf(char);
    if (index >= 0) {
      buffer.write(to[index]);
    } else if (char == 'œ' || char == 'Œ') {
      buffer.write(char == 'œ' ? 'oe' : 'OE');
    } else if (char == 'æ' || char == 'Æ') {
      buffer.write(char == 'æ' ? 'ae' : 'AE');
    } else {
      buffer.write(char);
    }
  }
  return buffer.toString();
}

/// SEPA references: everything from the first one on is noise.
final _references = RegExp(
  r'(\bECH/|\bID EMETTEUR/|\bMDT/|\bREF/|\bRUM\b|\bLIB/|\bNPY/|\bRCUR/)',
);

/// Masked card numbers: "CARTE X4821", "CB*4821".
final _cards = RegExp(r'\b(CARTE\s+X\w*|CB\s*\*\s*\d+|X\d{3,})\b');

/// Payment processor prefixes: "CRV*", "SUMUP *".
final _processor = RegExp(r'^[A-Z]{2,6}\s?\*(?=\s*[A-Z])');

/// Dates and long digit runs: "02/11", "02/11/26", "0211", "301126".
final _dates = RegExp(r'\b\d{1,2}[/.-]\d{1,2}([/.-]\d{2,4})?\b|\d{4,}');

/// The operation words of R10, longest first so "VIR SEPA RECU" goes
/// before "VIR SEPA" and "VIR". Month names change every month too: a
/// salary "SALAIRE NOVEMBRE" and "SALAIRE DECEMBRE" is one payee.
const _operationWords = [
  'PAIEMENT PAR CARTE',
  'PAIEMENT CB',
  'PAIEMENT PSC',
  'FACTURE CARTE',
  'VIR SEPA RECU',
  'VIR SEPA EMIS',
  'VIR SEPA',
  'VIR INST',
  'PRLV SEPA',
  'PRELEVEMENT SEPA',
  'PRELEVEMENT',
  'RETRAIT DAB',
  'VIREMENT',
  'CARTE',
  'PRLV',
  'VIR',
  'CB',
  'JANVIER',
  'FEVRIER',
  'MARS',
  'AVRIL',
  'MAI',
  'JUIN',
  'JUILLET',
  'AOUT',
  'SEPTEMBRE',
  'OCTOBRE',
  'NOVEMBRE',
  'DECEMBRE',
  'JANUARY',
  'FEBRUARY',
  'MARCH',
  'APRIL',
  'JUNE',
  'JULY',
  'AUGUST',
  'SEPTEMBER',
  'OCTOBER',
  'NOVEMBER',
  'DECEMBER',
];

final _operations = RegExp(
  '(?<![A-Z0-9])(${_operationWords.map(RegExp.escape).join('|')})'
  r'(?![A-Z0-9])',
);

/// The words left of an upper-case [label] once R10's parts are removed.
List<String> _clean(String label) {
  var text = label;
  final reference = _references.firstMatch(text);
  if (reference != null) text = text.substring(0, reference.start);
  text = text
      .replaceFirst(_processor, ' ')
      .replaceAll(_cards, ' ')
      .replaceAll(_dates, ' ')
      .replaceAll(_operations, ' ');
  return [
    for (final word in text.split(RegExp(r'\s+')))
      if (RegExp(r'[A-Za-z0-9À-ÿ]').hasMatch(word))
        word.replaceAll(RegExp(r'^[^\wÀ-ÿ]+|[^\wÀ-ÿ.]+$'), ''),
  ].where((w) => w.isNotEmpty).toList();
}

/// Words kept in capitals: legal forms and well-known acronyms.
const _acronyms = {
  'SA',
  'SAS',
  'SASU',
  'SARL',
  'EURL',
  'SCI',
  'SNC',
  'SCP',
  'GIE',
  'EDF',
  'SNCF',
  'RATP',
  'CPAM',
  'CAF',
  'URSSAF',
  'SFR',
  'UGC',
  'BNP',
  'LCL',
  'TV',
  'DGFIP',
  'MSA',
  'APRR',
  'SANEF',
  'LEP',
  'LDDS',
  'PEL',
  'TGV',
  'OPH',
  'HLM',
};

/// "CARREFOUR" is "Carrefour"; "E.LECLERC" is "E.Leclerc";
/// "NETFLIX.COM" is "Netflix.com"; "SAS" stays "SAS".
String _titleCase(String word) {
  if (_acronyms.contains(foldText(word))) return word;
  final parts = word.split('.');
  final buffer = StringBuffer();
  for (final (i, part) in parts.indexed) {
    if (i > 0) buffer.write('.');
    final capital = i == 0 || parts[i - 1].length == 1;
    if (part.isEmpty) continue;
    buffer.write(
      capital
          ? part[0].toUpperCase() + part.substring(1).toLowerCase()
          : part.toLowerCase(),
    );
  }
  return buffer.toString();
}
