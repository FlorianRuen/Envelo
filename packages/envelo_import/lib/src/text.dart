import 'dart:convert';

/// Turns the bytes of a bank export into text (spec 0009, R4).
///
/// UTF-8, with or without a byte order mark, when the bytes are valid
/// UTF-8; Windows-1252 otherwise (French banks' CSV and OFX). An OFX header
/// saying `CHARSET:1252` (or ISO-8859-1) is followed. Line endings are
/// turned into `\n`.
String decodeBankText(List<int> bytes) {
  var data = bytes;
  if (data.length >= 3 &&
      data[0] == 0xEF &&
      data[1] == 0xBB &&
      data[2] == 0xBF) {
    data = data.sublist(3);
  }
  final String text;
  if (_declaresWindows1252(data)) {
    text = decodeWindows1252(data);
  } else {
    text = _tryUtf8(data) ?? decodeWindows1252(data);
  }
  return text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
}

String? _tryUtf8(List<int> bytes) {
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return null;
  }
}

bool _declaresWindows1252(List<int> bytes) {
  final head = String.fromCharCodes(bytes.take(400));
  if (!head.trimLeft().startsWith('OFXHEADER')) return false;
  final charset = RegExp(r'CHARSET:\s*(\S+)').firstMatch(head)?.group(1);
  return charset != null &&
      RegExp(
        r'^(1252|8859-1|ISO-8859-1|LATIN1)$',
        caseSensitive: false,
      ).hasMatch(charset);
}

/// Decodes Windows-1252: Latin-1, except 0x80 to 0x9F, where it puts the
/// euro sign, curly quotes, dashes and a few letters.
String decodeWindows1252(List<int> bytes) {
  final buffer = StringBuffer();
  for (final byte in bytes) {
    if (byte >= 0x80 && byte <= 0x9F) {
      buffer.writeCharCode(_windows1252High[byte - 0x80]);
    } else {
      buffer.writeCharCode(byte);
    }
  }
  return buffer.toString();
}

/// Windows-1252 code points for 0x80 to 0x9F; the five undefined bytes are
/// kept as their Latin-1 control code.
const _windows1252High = [
  0x20AC, 0x0081, 0x201A, 0x0192, 0x201E, 0x2026, 0x2020, 0x2021, //
  0x02C6, 0x2030, 0x0160, 0x2039, 0x0152, 0x008D, 0x017D, 0x008F, //
  0x0090, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014, //
  0x02DC, 0x2122, 0x0161, 0x203A, 0x0153, 0x009D, 0x017E, 0x0178, //
];

/// Encodes [text] in Windows-1252. Characters it cannot hold become `?`.
/// Used to build test files the way banks write them.
List<int> encodeWindows1252(String text) => [
  for (final rune in text.runes)
    if (rune < 0x80 || (rune >= 0xA0 && rune <= 0xFF))
      rune
    else if (_windows1252High.indexOf(rune) case final index when index >= 0)
      0x80 + index
    else
      0x3F,
];
