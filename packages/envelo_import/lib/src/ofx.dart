import 'package:envelo_core/envelo_core.dart';

import 'statement.dart';
import 'values.dart';

/// True when [text] is an OFX file: an `OFXHEADER:` header, an `<?OFX`
/// processing instruction or an `<OFX>` tag (spec 0009, R4).
bool looksLikeOfx(String text) {
  final head = text.trimLeft();
  return head.startsWith('OFXHEADER') ||
      head.contains('<?OFX') ||
      RegExp('<OFX>', caseSensitive: false).hasMatch(text);
}

/// The result of reading an OFX file.
sealed class OfxRead {
  const OfxRead();
}

final class OfxStatement extends OfxRead {
  const OfxStatement(this.statement);

  final Statement statement;
}

/// The file holds balances and no operation.
final class OfxBalancesOnly extends OfxRead {
  const OfxBalancesOnly();
}

/// No operation could be read.
final class OfxUnreadable extends OfxRead {
  const OfxUnreadable();
}

/// Reads the operations of an OFX file, 1.x (SGML, closing tags optional)
/// or 2.x (XML), bank (`STMTRS`) or card (`CCSTMTRS`) statements (R6).
///
/// Tolerant of what real files get wrong: no signon block, an unknown
/// account type, the whole file on one line, a `DTUSER` that is not a date
/// (only `DTPOSTED` is used).
OfxRead readOfx(String text, Currency currency) {
  final body = _body(text);
  final chunks = body.split(RegExp('<STMTTRN>', caseSensitive: false));
  final lines = <StatementLine>[];
  var notRead = 0;
  for (final chunk in chunks.skip(1)) {
    final end = chunk.toUpperCase().indexOf('</STMTTRN>');
    final fields = _leaves(end < 0 ? chunk : chunk.substring(0, end));
    final date = _date(fields['DTPOSTED']);
    final amount = parseAmount(
      fields['TRNAMT'] ?? '',
      _ofxMark(fields['TRNAMT'] ?? ''),
      currency,
    );
    if (date == null || amount == null || amount.isZero) {
      notRead++;
      continue;
    }
    lines.add(
      StatementLine(
        date: date,
        amount: amount,
        label: _label(fields['NAME'], fields['MEMO']),
        bankId: _nonEmpty(fields['FITID']),
        type: _nonEmpty(fields['TRNTYPE'])?.toUpperCase(),
      ),
    );
  }

  if (lines.isEmpty) {
    final hasBalance = RegExp(
      '<(LEDGERBAL|AVAILBAL|BALAMT)>',
      caseSensitive: false,
    ).hasMatch(body);
    return hasBalance && notRead == 0
        ? const OfxBalancesOnly()
        : const OfxUnreadable();
  }
  final header = _leaves(
    body.split(RegExp('<STMTTRN>', caseSensitive: false)).first,
  );
  return OfxStatement(
    Statement(
      lines: lines,
      notRead: notRead,
      accountId: _nonEmpty(header['ACCTID']),
      currencyCode: _nonEmpty(header['CURDEF'])?.toUpperCase(),
      start: _date(header['DTSTART']),
      end: _date(header['DTEND']),
    ),
  );
}

/// The text from `<OFX>` on, without the SGML header or the XML prologue.
String _body(String text) {
  final start = text.toUpperCase().indexOf('<OFX>');
  return start < 0 ? text : text.substring(start);
}

/// The leaf elements of [text]: `<TAG>value`, closed or not. The first
/// value of each tag is kept.
Map<String, String> _leaves(String text) {
  final fields = <String, String>{};
  for (final match in RegExp(r'<([A-Za-z0-9.]+)>([^<\n]*)').allMatches(text)) {
    final value = _unescape(match.group(2)!.trim());
    if (value.isEmpty) continue;
    fields.putIfAbsent(match.group(1)!.toUpperCase(), () => value);
  }
  return fields;
}

String _unescape(String value) => value
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'")
    .replaceAll('&amp;', '&');

/// The first eight digits as `yyyymmdd`; null when they are not a date.
CalendarDate? _date(String? value) {
  final match = RegExp(r'^(\d{4})(\d{2})(\d{2})').firstMatch(value ?? '');
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (month < 1 || month > 12) return null;
  if (day < 1 || day > CalendarDate.daysInMonth(year, month)) return null;
  return CalendarDate(year, month, day);
}

/// OFX amounts use a point; some banks write a comma.
DecimalMark _ofxMark(String amount) =>
    amount.contains(',') && !amount.contains('.')
    ? DecimalMark.comma
    : DecimalMark.point;

/// `NAME`, followed by `MEMO` when it adds something.
String _label(String? name, String? memo) {
  final n = _collapse(name ?? '');
  final m = _collapse(memo ?? '');
  if (m.isEmpty) return n;
  if (n.isEmpty || m.startsWith(n)) return m;
  if (n.contains(m)) return n;
  return '$n $m';
}

String _collapse(String text) => text.trim().replaceAll(RegExp(r'\s+'), ' ');

String? _nonEmpty(String? value) =>
    value == null || value.trim().isEmpty ? null : value.trim();
