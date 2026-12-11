import 'package:envelo_core/envelo_core.dart';

/// One operation read from a bank export (spec 0009, R6, R7).
final class StatementLine {
  const StatementLine({
    required this.date,
    required this.amount,
    required this.label,
    this.bankId,
    this.merchant,
    this.category,
    this.parentCategory,
    this.type,
  });

  /// The booking date (OFX `DTPOSTED`, the CSV's operation date).
  final CalendarDate date;

  /// Negative for money going out, positive for money coming in.
  final Money amount;

  /// The bank's label, spaces collapsed.
  final String label;

  /// The bank's id for the line (OFX `FITID`), when it gives one.
  final String? bankId;

  /// A cleaned merchant name given by the bank (BoursoBank's "Libellé
  /// Suggéré"), when it gives one.
  final String? merchant;

  /// The bank's own category and its parent (BoursoBank), when given.
  final String? category;
  final String? parentCategory;

  /// The OFX `TRNTYPE` in upper case (`DEBIT`, `CREDIT`, `ATM`…), when
  /// given.
  final String? type;

  @override
  String toString() => '$date ${amount.toDecimalString()} $label';
}

/// What a file holds: its lines, in the order of the file.
final class Statement {
  const Statement({
    required this.lines,
    this.notRead = 0,
    this.accountId,
    this.currencyCode,
    this.start,
    this.end,
  });

  final List<StatementLine> lines;

  /// Rows left out while reading (R9): no date or no amount, totals and
  /// balances, pending or cancelled rows, zero amounts.
  final int notRead;

  /// The account number, when the file gives it. Not shown; used to tell
  /// accounts apart.
  final String? accountId;

  /// The file's currency (OFX `CURDEF`, a currency column), when given.
  final String? currencyCode;

  /// The range the file covers (OFX `DTSTART`, `DTEND`), when given.
  final CalendarDate? start;
  final CalendarDate? end;

  /// The first and last dates of the lines, or of [start] and [end] when
  /// the file says it covers more.
  CalendarDate? get firstDate => _bound(start, (a, b) => a < b);
  CalendarDate? get lastDate => _bound(end, (a, b) => a > b);

  CalendarDate? _bound(
    CalendarDate? declared,
    bool Function(CalendarDate, CalendarDate) better,
  ) {
    CalendarDate? best = declared;
    for (final line in lines) {
      if (best == null || better(line.date, best)) best = line.date;
    }
    return best;
  }
}
