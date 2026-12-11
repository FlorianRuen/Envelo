import 'package:envelo_core/envelo_core.dart';

import 'csv.dart';
import 'ofx.dart';
import 'statement.dart';
import 'text.dart';

/// Why a file gives no line (spec 0009, R5). Each has its own message.
enum BankExportProblem {
  /// Nothing Envelo can read: download it again as OFX or CSV.
  unreadable,

  /// A format banks offer that Envelo does not read: Excel, QIF.
  otherFormat,

  /// Balances, and no operation.
  balancesOnly,

  /// Another currency than the budget's.
  otherCurrency,
}

/// The outcome of reading one bank export.
sealed class BankExportRead {
  const BankExportRead();
}

/// The file was read.
final class BankExportLines extends BankExportRead {
  const BankExportLines(this.statement, {this.mapping});

  final Statement statement;

  /// For a CSV file, the columns used.
  final CsvMapping? mapping;
}

/// A CSV file whose columns the person must choose (R8).
final class BankExportNeedsMapping extends BankExportRead {
  const BankExportNeedsMapping(this.preview);

  final CsvPreview preview;
}

final class BankExportFailed extends BankExportRead {
  const BankExportFailed(this.problem, {this.currencyCode});

  final BankExportProblem problem;

  /// For [BankExportProblem.otherCurrency], the file's currency.
  final String? currencyCode;
}

/// Reads a bank export from its bytes (R4): OFX or CSV, recognised by
/// their content, in [currency]. [mapping] is the CSV mapping the person
/// chose; [savedMappings] the ones chosen before, by [CsvPreview.key].
BankExportRead readBankExport(
  List<int> bytes,
  Currency currency, {
  CsvMapping? mapping,
  Map<String, CsvMapping> savedMappings = const {},
}) {
  if (_startsWith(bytes, const [0x50, 0x4B, 0x03, 0x04]) ||
      _startsWith(bytes, const [0xD0, 0xCF, 0x11, 0xE0])) {
    // An .xlsx is a ZIP file, an .xls an OLE file.
    return const BankExportFailed(BankExportProblem.otherFormat);
  }
  return readBankExportText(
    decodeBankText(bytes),
    currency,
    mapping: mapping,
    savedMappings: savedMappings,
  );
}

/// Reads a bank export pasted as text (R3), like [readBankExport].
BankExportRead readBankExportText(
  String text,
  Currency currency, {
  CsvMapping? mapping,
  Map<String, CsvMapping> savedMappings = const {},
}) {
  final normalized = text
      .replaceFirst('﻿', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  final head = normalized.trimLeft();
  if (head.isEmpty) return const BankExportFailed(BankExportProblem.unreadable);
  if (RegExp(r'^!(Type|Account|Option)', caseSensitive: false).hasMatch(head) ||
      RegExp(
        r'^<(!DOCTYPE html|html|table)',
        caseSensitive: false,
      ).hasMatch(head)) {
    // QIF, or an "Excel" export that is really an HTML table.
    return const BankExportFailed(BankExportProblem.otherFormat);
  }
  if (looksLikeOfx(normalized)) {
    return switch (readOfx(normalized, currency)) {
      OfxStatement(:final statement)
          when statement.currencyCode != null &&
              statement.currencyCode != currency.code =>
        BankExportFailed(
          BankExportProblem.otherCurrency,
          currencyCode: statement.currencyCode,
        ),
      OfxStatement(:final statement) => BankExportLines(statement),
      OfxBalancesOnly() => const BankExportFailed(
        BankExportProblem.balancesOnly,
      ),
      OfxUnreadable() => const BankExportFailed(BankExportProblem.unreadable),
    };
  }
  return switch (readCsv(
    normalized,
    currency,
    mapping: mapping,
    savedMappings: savedMappings,
  )) {
    CsvStatement(:final statement, mapping: final used)
        when statement.lines.isNotEmpty =>
      BankExportLines(statement, mapping: used),
    CsvStatement() => const BankExportFailed(BankExportProblem.unreadable),
    CsvNeedsMapping(:final preview) => BankExportNeedsMapping(preview),
    CsvBalancesOnly() => const BankExportFailed(BankExportProblem.balancesOnly),
    CsvUnreadable() => const BankExportFailed(BankExportProblem.unreadable),
    CsvOtherCurrency(:final currencyCode) => BankExportFailed(
      BankExportProblem.otherCurrency,
      currencyCode: currencyCode,
    ),
  };
}

bool _startsWith(List<int> bytes, List<int> prefix) {
  if (bytes.length < prefix.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    if (bytes[i] != prefix[i]) return false;
  }
  return true;
}

/// The lines of several files read together (R3). The same operation in
/// two files (a CSV and an OFX of the same account: same date, same
/// amount, one label the start of the other, punctuation aside) counts once, with the longer
/// label: OFX `NAME` may be cut at 32 characters. Identical lines within
/// one file are kept: two coffees on the same day are two lines.
List<StatementLine> mergeStatements(List<Statement> statements) {
  final merged = <StatementLine>[];
  final origin = <int>[];
  for (final (file, statement) in statements.indexed) {
    final taken = <int>{};
    for (final line in statement.lines) {
      final match = _sameIndex(merged, origin, taken, file, line);
      if (match == null) {
        merged.add(line);
        origin.add(file);
        taken.add(merged.length - 1);
        continue;
      }
      taken.add(match);
      merged[match] = _longer(merged[match], line);
    }
  }
  return merged;
}

int? _sameIndex(
  List<StatementLine> merged,
  List<int> origin,
  Set<int> taken,
  int file,
  StatementLine line,
) {
  final label = _key(line.label);
  for (var i = 0; i < merged.length; i++) {
    if (origin[i] == file || taken.contains(i)) continue;
    final other = merged[i];
    if (other.date != line.date || other.amount != line.amount) continue;
    final otherLabel = _key(other.label);
    if (otherLabel.startsWith(label) || label.startsWith(otherLabel)) return i;
  }
  return null;
}

/// The label to compare, upper case, letters and digits only: Crédit
/// Mutuel's OFX writes a point where its CSV has a space.
String _key(String label) => label
    .toUpperCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .trim();

StatementLine _longer(StatementLine a, StatementLine b) {
  final keep = b.label.length > a.label.length ? b : a;
  final other = identical(keep, a) ? b : a;
  return StatementLine(
    date: keep.date,
    amount: keep.amount,
    label: keep.label,
    bankId: keep.bankId ?? other.bankId,
    merchant: keep.merchant ?? other.merchant,
    category: keep.category ?? other.category,
    parentCategory: keep.parentCategory ?? other.parentCategory,
    type: keep.type ?? other.type,
  );
}
