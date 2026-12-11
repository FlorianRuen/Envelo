import 'package:envelo_core/envelo_core.dart';

import 'statement.dart';
import 'values.dart';

/// Which columns of a CSV file hold what (spec 0009, R7, R8). Found by
/// [readCsv], or chosen by the person on the mapping screen and remembered
/// for files with the same header row.
final class CsvMapping {
  const CsvMapping({
    required this.separator,
    required this.dateColumn,
    required this.labelColumn,
    required this.dateOrder,
    this.headerRow,
    this.amountColumn,
    this.debitColumn,
    this.creditColumn,
    this.merchantColumn,
    this.categoryColumn,
    this.parentCategoryColumn,
    this.currencyColumn,
    this.statusColumn,
  }) : assert(
         amountColumn != null || (debitColumn != null && creditColumn != null),
         'one amount column, or a debit and a credit column',
       );

  final String separator;

  /// The index of the header row among the file's rows, null when the file
  /// has none. Rows above it are skipped.
  final int? headerRow;

  final int dateColumn;
  final int labelColumn;

  /// One signed amount, or a [debitColumn] and a [creditColumn].
  final int? amountColumn;
  final int? debitColumn;
  final int? creditColumn;

  final DateOrder dateOrder;

  /// Columns some banks add: a cleaned merchant name, their own category
  /// and its parent, the currency, a status (pending, cancelled).
  final int? merchantColumn;
  final int? categoryColumn;
  final int? parentCategoryColumn;
  final int? currencyColumn;
  final int? statusColumn;

  CsvMapping copyWith({
    int? dateColumn,
    int? labelColumn,
    int? amountColumn,
    int? debitColumn,
    int? creditColumn,
    DateOrder? dateOrder,
    bool twoAmountColumns = false,
  }) => CsvMapping(
    separator: separator,
    headerRow: headerRow,
    dateColumn: dateColumn ?? this.dateColumn,
    labelColumn: labelColumn ?? this.labelColumn,
    amountColumn: twoAmountColumns ? null : amountColumn ?? this.amountColumn,
    debitColumn: twoAmountColumns ? debitColumn ?? this.debitColumn : null,
    creditColumn: twoAmountColumns ? creditColumn ?? this.creditColumn : null,
    dateOrder: dateOrder ?? this.dateOrder,
    merchantColumn: merchantColumn,
    categoryColumn: categoryColumn,
    parentCategoryColumn: parentCategoryColumn,
    currencyColumn: currencyColumn,
    statusColumn: statusColumn,
  );

  Map<String, Object?> toJson() => {
    'separator': separator,
    'headerRow': headerRow,
    'date': dateColumn,
    'label': labelColumn,
    'amount': amountColumn,
    'debit': debitColumn,
    'credit': creditColumn,
    'dayFirst': dateOrder == DateOrder.dayFirst,
    'merchant': merchantColumn,
    'category': categoryColumn,
    'parentCategory': parentCategoryColumn,
    'currency': currencyColumn,
    'status': statusColumn,
  };

  /// Null when [json] is not a mapping written by [toJson].
  static CsvMapping? fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    int? column(String key) => switch (json[key]) {
      final int value when value >= 0 => value,
      _ => null,
    };
    final separator = json['separator'];
    final date = column('date');
    final label = column('label');
    final amount = column('amount');
    final debit = column('debit');
    final credit = column('credit');
    if (separator is! String || separator.length != 1) return null;
    if (date == null || label == null) return null;
    if (amount == null && (debit == null || credit == null)) return null;
    return CsvMapping(
      separator: separator,
      headerRow: column('headerRow'),
      dateColumn: date,
      labelColumn: label,
      amountColumn: amount,
      debitColumn: amount == null ? debit : null,
      creditColumn: amount == null ? credit : null,
      dateOrder: json['dayFirst'] == false
          ? DateOrder.monthFirst
          : DateOrder.dayFirst,
      merchantColumn: column('merchant'),
      categoryColumn: column('category'),
      parentCategoryColumn: column('parentCategory'),
      currencyColumn: column('currency'),
      statusColumn: column('status'),
    );
  }
}

/// Why the person has to choose the columns (R8).
enum CsvMappingReason {
  /// The date, the label or the amount could not be found.
  columns,

  /// Every day is 12 or less and both orders fit: day first is proposed.
  dateOrder,
}

/// What the mapping screen shows: the first rows as a table, and what was
/// detected, to start from (R8).
final class CsvPreview {
  const CsvPreview({
    required this.separator,
    required this.header,
    required this.rows,
    required this.reason,
    this.headerRow,
    this.proposed,
  });

  final String separator;

  /// The header row's cells; empty when the file has no header row.
  final List<String> header;
  final int? headerRow;

  /// The first five data rows.
  final List<List<String>> rows;

  final CsvMappingReason reason;

  /// What detection found, complete or not; null when it found nothing.
  final CsvMapping? proposed;

  /// The number of columns of the table.
  int get columnCount => [
    header.length,
    for (final row in rows) row.length,
  ].fold(0, (a, b) => a > b ? a : b);

  /// Identifies files of the same shape: a mapping chosen for this file is
  /// reused for the next one with the same key (R8).
  String get key => '$separator|${header.join(separator)}|$columnCount';
}

/// The outcome of reading a CSV file.
sealed class CsvRead {
  const CsvRead();
}

final class CsvStatement extends CsvRead {
  const CsvStatement(this.statement, this.mapping);

  final Statement statement;

  /// The mapping used, to remember it when the person chose it.
  final CsvMapping mapping;
}

final class CsvNeedsMapping extends CsvRead {
  const CsvNeedsMapping(this.preview);

  final CsvPreview preview;
}

final class CsvBalancesOnly extends CsvRead {
  const CsvBalancesOnly();
}

final class CsvUnreadable extends CsvRead {
  const CsvUnreadable();
}

/// The file's currency is not the budget's.
final class CsvOtherCurrency extends CsvRead {
  const CsvOtherCurrency(this.currencyCode);

  final String currencyCode;
}

/// Reads a CSV export (R7 to R9): finds the separator, the header row, the
/// columns, the date order and the decimal marks, or uses [mapping] when
/// the person chose one. [savedMappings] are mappings chosen before, by
/// [CsvPreview.key].
CsvRead readCsv(
  String text,
  Currency currency, {
  CsvMapping? mapping,
  Map<String, CsvMapping> savedMappings = const {},
}) {
  final lines = text.split('\n');
  final separator = mapping?.separator ?? _detectSeparator(lines);
  if (separator == null) return const CsvUnreadable();
  final rows = [for (final line in lines) splitCsvLine(line, separator)];
  final width = _modalWidth(rows);

  final headerRow = mapping != null
      ? mapping.headerRow
      : _findHeader(rows, width) ?? _unnamedHeader(rows, width);
  final header = headerRow == null
      ? const <String>[]
      : rows[headerRow].map(_cell).toList();
  final dataStart = headerRow == null ? 0 : headerRow + 1;
  final data = [
    for (final row in rows.skip(dataStart))
      if (!(row.length == 1 && row.single.trim().isEmpty)) row,
  ];

  if (mapping != null) return _read(data, header, mapping, currency);

  final preview = CsvPreview(
    separator: separator,
    header: header,
    headerRow: headerRow,
    rows: data.take(5).map((r) => r.map(_cell).toList()).toList(),
    reason: CsvMappingReason.columns,
  );
  final saved = savedMappings[preview.key];
  if (saved != null) return _read(data, header, saved, currency);

  final detected = _detect(separator, headerRow, header, data, width);
  if (detected == null) {
    // Crédit Mutuel's "only the balance of all accounts": a balance column
    // and no date column.
    final named = rows.take(30).map((r) => r.map(_name).toSet());
    if (named.any((n) => n.any(_balanceNames.contains)) &&
        !named.any((n) => n.any(_dateNames.contains))) {
      return const CsvBalancesOnly();
    }
    return CsvNeedsMapping(preview);
  }
  final (proposed, certainOrder) = detected;
  if (!certainOrder) {
    return CsvNeedsMapping(
      CsvPreview(
        separator: separator,
        header: header,
        headerRow: headerRow,
        rows: preview.rows,
        reason: CsvMappingReason.dateOrder,
        proposed: proposed,
      ),
    );
  }
  final read = _read(data, header, proposed, currency);
  if (read is CsvStatement && read.statement.lines.isEmpty) {
    return CsvNeedsMapping(
      CsvPreview(
        separator: separator,
        header: header,
        headerRow: headerRow,
        rows: preview.rows,
        reason: CsvMappingReason.columns,
        proposed: proposed,
      ),
    );
  }
  return read;
}

/// The table of a CSV file and the columns found, for the "Columns"
/// action of the review (R31): the person can change a mapping that
/// worked. [mapping], when given, is shown instead of what detection
/// finds. Null when the text is not a table.
CsvPreview? previewCsv(String text, {CsvMapping? mapping}) {
  final lines = text
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n');
  final separator = mapping?.separator ?? _detectSeparator(lines);
  if (separator == null) return null;
  final rows = [for (final line in lines) splitCsvLine(line, separator)];
  final width = _modalWidth(rows);
  final headerRow = mapping != null
      ? mapping.headerRow
      : _findHeader(rows, width) ?? _unnamedHeader(rows, width);
  final header = headerRow == null
      ? const <String>[]
      : rows[headerRow].map(_cell).toList();
  final data = [
    for (final row in rows.skip(headerRow == null ? 0 : headerRow + 1))
      if (!(row.length == 1 && row.single.trim().isEmpty)) row,
  ];
  return CsvPreview(
    separator: separator,
    header: header,
    headerRow: headerRow,
    rows: data.take(5).map((r) => r.map(_cell).toList()).toList(),
    reason: CsvMappingReason.columns,
    proposed: mapping ?? _detect(separator, headerRow, header, data, width)?.$1,
  );
}

/// Splits one CSV line on [separator]. Quoted fields may hold the
/// separator; a doubled quote inside them is a quote.
List<String> splitCsvLine(String line, String separator) {
  final cells = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  for (var i = 0; i < line.length; i++) {
    final char = line[i];
    if (quoted) {
      if (char == '"') {
        if (i + 1 < line.length && line[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        cell.write(char);
      }
    } else if (char == '"' && cell.toString().trim().isEmpty) {
      cell.clear();
      quoted = true;
    } else if (char == separator) {
      cells.add(cell.toString());
      cell.clear();
    } else {
      cell.write(char);
    }
  }
  cells.add(cell.toString());
  return cells;
}

const _separators = [';', '\t', '|', ','];

/// The separator that splits the most rows into the same number of
/// columns, at least three. A colon only when nothing else fits: labels
/// hold colons.
String? _detectSeparator(List<String> lines) {
  final sample = [
    for (final line in lines)
      if (line.trim().isNotEmpty) line,
  ].take(60).toList();
  if (sample.isEmpty) return null;
  String? best;
  var bestScore = 0;
  for (final separator in _separators) {
    final score = _score(sample, separator);
    if (score > bestScore) {
      best = separator;
      bestScore = score;
    }
  }
  if (best == null && _score(sample, ':') > 0) return ':';
  return best;
}

/// The number of rows with the most common column count, when that count
/// is at least three and the header row, if any, has it too.
int _score(List<String> lines, String separator) {
  final rows = [for (final line in lines) splitCsvLine(line, separator)];
  final width = _modalWidth(rows);
  if (width < 3) return 0;
  final header = _findHeader(rows, width);
  final named = rows.any(
    (row) => row.any((c) => _dateNames.contains(_name(c))),
  );
  if (named && header == null) return 0;
  return rows.where((row) => row.length == width).length;
}

int _modalWidth(List<List<String>> rows) {
  final counts = <int, int>{};
  for (final row in rows) {
    if (row.length == 1 && row.single.trim().isEmpty) continue;
    counts[row.length] = (counts[row.length] ?? 0) + 1;
  }
  var width = 0;
  var most = 0;
  counts.forEach((w, n) {
    if (n > most || (n == most && w > width)) {
      width = w;
      most = n;
    }
  });
  return width;
}

/// The first of the first 30 rows that names a date column and an amount
/// column (or a debit column), with the file's usual width.
int? _findHeader(List<List<String>> rows, int width) {
  for (var i = 0; i < rows.length && i < 30; i++) {
    final names = rows[i].map(_name).toSet();
    if (rows[i].length != width) continue;
    final hasDate = names.any(_dateNames.contains);
    final hasAmount = names.any(
      (n) =>
          _amountNames.contains(n) ||
          _debitNames.contains(n) ||
          _balanceNames.contains(n),
    );
    if (hasDate && hasAmount) return i;
  }
  return null;
}

/// A first row with no date above rows that have one: a header whose
/// names Envelo does not know.
int? _unnamedHeader(List<List<String>> rows, int width) {
  final filled = [
    for (final (i, row) in rows.indexed)
      if (row.length == width) i,
  ];
  if (filled.length < 2) return null;
  bool hasDate(int i) => rows[i].any((c) => DateCell.parse(c) != null);
  final first = filled.first;
  if (hasDate(first)) return null;
  return filled.skip(1).take(5).every(hasDate) ? first : null;
}

String _cell(String cell) => cell.trim();

/// A header cell, lower case, without accents, quotes, units in
/// parentheses or punctuation: "Date Opération" is "date operation",
/// "Montant (EUR)" is "montant".
String _name(String cell) =>
    _fold(cell)
        .replaceAll(RegExp(r'\(.*?\)'), '')
        .replaceAll(RegExp(r"[^a-z0-9 ]"), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

String _fold(String text) {
  const from = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿœæÀÂÄÁÃÅÇÉÈÊËÍÌÎÏÑÓÒÔÖÕÚÙÛÜÝŒÆ';
  const to = 'aaaaaaceeeeiiiinooooouuuuyyoaAAAAAACEEEEIIIINOOOOOUUUUYOA';
  final buffer = StringBuffer();
  for (final char in text.split('')) {
    final index = from.indexOf(char);
    buffer.write(index < 0 ? char : to[index]);
  }
  return buffer.toString().toLowerCase();
}

const _dateNames = {
  'date',
  'date operation',
  'date d operation',
  'date de l operation',
  'dateop',
  'date comptable',
  'date de comptabilisation',
  'booking date',
  'transaction date',
  'date de transaction',
  'operation date',
  ..._valueDateNames,
};
const _valueDateNames = {
  'date de valeur',
  'date valeur',
  'dateval',
  'value date',
};
const _labelNames = {
  'libelle',
  'label',
  'description',
  'libelle operation',
  'libelle de l operation',
  'intitule',
  'operation',
  'details',
  'nature de l operation',
  'wording',
  'libelle simplifie',
  'motif',
};
const _merchantNames = {
  'libelle suggere',
  'supplierfound',
  'merchant',
  'commercant',
  'marchand',
};
const _categoryNames = {'categorie', 'category', 'sous categorie'};
const _parentCategoryNames = {
  'categorie parente',
  'categoryparent',
  'parent category',
};
const _amountNames = {
  'montant',
  'amount',
  'somme',
  'montant de l operation',
  'valeur montant',
};
const _debitNames = {'debit', 'debits', 'montant debit', 'debit euros'};
const _creditNames = {'credit', 'credits', 'montant credit', 'credit euros'};
const _balanceNames = {'solde', 'balance', 'accountbalance', 'nouveau solde'};
const _currencyNames = {'devise', 'currency', 'monnaie'};
const _statusNames = {'statut', 'status', 'etat'};

/// The mapping found in [data], and whether the date order is certain.
(CsvMapping, bool)? _detect(
  String separator,
  int? headerRow,
  List<String> header,
  List<List<String>> data,
  int width,
) {
  final rows = data.where((r) => r.length >= width - 1).toList();
  if (rows.isEmpty) return null;
  final names = [for (final h in header) _name(h)];
  int? named(Set<String> set, {Set<int> except = const {}}) {
    for (var i = 0; i < names.length; i++) {
      if (set.contains(names[i]) && !except.contains(i)) return i;
    }
    return null;
  }

  List<String> column(int index) => [
    for (final row in rows)
      if (index < row.length) row[index],
  ];
  bool isDates(int index) {
    final cells = column(index).where((c) => c.trim().isNotEmpty).toList();
    return cells.isNotEmpty &&
        cells.where((c) => DateCell.parse(c) != null).length >=
            cells.length * 0.8;
  }

  bool isAmounts(int index) {
    final cells = column(index).where((c) => c.trim().isNotEmpty).toList();
    if (cells.isEmpty) return false;
    final mark = detectDecimalMark(cells);
    return cells
            .where((c) => parseAmount(c, mark, Currency.eur) != null)
            .length >=
        cells.length * 0.8;
  }

  // The date: the operation date, before the value date.
  int? date = named(_dateNames.difference(_valueDateNames));
  if (date == null || !isDates(date)) {
    date = named(_valueDateNames);
  }
  if (date != null && !isDates(date)) date = null;
  if (date == null && header.isEmpty) {
    for (var i = 0; i < width; i++) {
      if (isDates(i)) {
        date = i;
        break;
      }
    }
  }
  if (date == null) return null;

  // The amount: debit and credit, or one signed column; a running balance
  // is never the amount.
  int? amount;
  int? debit = named(_debitNames);
  int? credit = named(_creditNames);
  if (debit == null || credit == null) {
    debit = null;
    credit = null;
    final candidates = <int>[
      for (var i = 0; i < names.length; i++)
        if (_amountNames.contains(names[i])) i,
      for (var i = 0; i < names.length; i++)
        if (_balanceNames.contains(names[i])) i,
    ].where(isAmounts).toList();
    if (header.isEmpty) {
      for (var i = 0; i < width; i++) {
        if (i != date && isAmounts(i) && !isDates(i)) candidates.add(i);
      }
    }
    amount = _pickAmount(candidates, column, single: header.isEmpty);
    if (amount == null) return null;
  }

  // The label: a named column, or the longest text.
  final used = {date, ?amount, ?debit, ?credit};
  int? label = named(_labelNames, except: used);
  if (label == null) {
    var longest = 0.0;
    for (var i = 0; i < width; i++) {
      if (used.contains(i) || isDates(i) || isAmounts(i)) continue;
      final cells = column(i);
      if (cells.isEmpty) continue;
      final average =
          cells.map((c) => c.trim().length).fold(0, (a, b) => a + b) /
          cells.length;
      if (average > longest) {
        longest = average;
        label = i;
      }
    }
  }
  if (label == null) return null;

  final order = detectDateOrder([
    for (final cell in column(date)) ?DateCell.parse(cell),
  ]);
  if (order == null) return null;

  return (
    CsvMapping(
      separator: separator,
      headerRow: headerRow,
      dateColumn: date,
      labelColumn: label,
      amountColumn: amount,
      debitColumn: debit,
      creditColumn: credit,
      dateOrder: order.order,
      merchantColumn: named(_merchantNames),
      categoryColumn: named(_categoryNames),
      parentCategoryColumn: named(_parentCategoryNames),
      currencyColumn: named(_currencyNames),
      statusColumn: named(_statusNames),
    ),
    order.certain,
  );
}

/// The first candidate that is not the running balance of another one.
/// With [single], found by content alone, only when exactly one candidate
/// is left: two amount columns that are not a balance are for the person
/// to choose.
int? _pickAmount(
  List<int> candidates,
  List<String> Function(int) column, {
  bool single = false,
}) {
  final distinct = candidates.toSet().toList();
  final amounts = [
    for (final candidate in distinct)
      if (!distinct.any(
        (other) =>
            other != candidate &&
            _isBalanceOf(column(candidate), column(other)),
      ))
        candidate,
  ];
  if (amounts.isEmpty || (single && amounts.length > 1)) return null;
  return amounts.first;
}

/// True when [balance] goes up and down by [amount], row by row, oldest
/// first or newest first, on most rows.
bool _isBalanceOf(List<String> balance, List<String> amount) {
  final n = balance.length < amount.length ? balance.length : amount.length;
  if (n < 3) return false;
  final markB = detectDecimalMark(balance);
  final markA = detectDecimalMark(amount);
  final b = [
    for (final c in balance) parseAmount(c, markB, Currency.eur)?.minor,
  ];
  final a = [
    for (final c in amount) parseAmount(c, markA, Currency.eur)?.minor,
  ];
  var up = 0;
  var down = 0;
  for (var i = 1; i < n; i++) {
    final (b0, b1, a0, a1) = (b[i - 1], b[i], a[i - 1], a[i]);
    if (b0 == null || b1 == null) continue;
    if (a1 != null && b1 - b0 == a1) up++;
    if (a0 != null && b0 - b1 == a0) down++;
  }
  final best = up > down ? up : down;
  return best >= (n - 1) * 0.7;
}

/// Reads [data] with [mapping].
CsvRead _read(
  List<List<String>> data,
  List<String> header,
  CsvMapping mapping,
  Currency currency,
) {
  String at(List<String> row, int? index) =>
      index == null || index >= row.length ? '' : row[index].trim();
  List<String> column(int? index) => [for (final row in data) at(row, index)];
  final amountMark = detectDecimalMark(column(mapping.amountColumn));
  final debitMark = detectDecimalMark(column(mapping.debitColumn));
  final creditMark = detectDecimalMark(column(mapping.creditColumn));

  final lines = <StatementLine>[];
  var notRead = 0;
  String? otherCurrency;
  for (final row in data) {
    final cells = DateCell.parse(at(row, mapping.dateColumn));
    final date = cells?.date(mapping.dateOrder);
    final label = at(row, mapping.labelColumn).replaceAll(RegExp(r'\s+'), ' ');
    Money? amount;
    if (mapping.amountColumn != null) {
      amount = parseAmount(at(row, mapping.amountColumn), amountMark, currency);
    } else {
      final debit = parseAmount(
        at(row, mapping.debitColumn),
        debitMark,
        currency,
      );
      final credit = parseAmount(
        at(row, mapping.creditColumn),
        creditMark,
        currency,
      );
      if (debit != null || credit != null) {
        amount =
            (credit?.abs() ?? Money.zero(currency)) -
            (debit?.abs() ?? Money.zero(currency));
      }
    }
    final status = _fold(at(row, mapping.statusColumn));
    final rowCurrency = at(row, mapping.currencyColumn).toUpperCase();
    if (date == null ||
        amount == null ||
        amount.isZero ||
        _isTotal(label) ||
        RegExp('attente|en cours|pending|annul|cancel|rejet')
            .hasMatch(status)) {
      notRead++;
      continue;
    }
    if (rowCurrency.isNotEmpty && rowCurrency != currency.code) {
      otherCurrency ??= rowCurrency;
      continue;
    }
    lines.add(
      StatementLine(
        date: date,
        amount: amount,
        label: label,
        merchant: _orNull(at(row, mapping.merchantColumn)),
        category: _orNull(at(row, mapping.categoryColumn)),
        parentCategory: _orNull(at(row, mapping.parentCategoryColumn)),
      ),
    );
  }
  // A file in another currency is refused as a whole (R5).
  if (otherCurrency != null) return CsvOtherCurrency(otherCurrency);
  return CsvStatement(Statement(lines: lines, notRead: notRead), mapping);
}

bool _isTotal(String label) => RegExp(
  r'^(solde|total|ancien solde|nouveau solde|balance)\b',
  caseSensitive: false,
).hasMatch(_fold(label));

String? _orNull(String value) => value.isEmpty ? null : value;
