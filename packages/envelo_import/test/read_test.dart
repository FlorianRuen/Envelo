import 'dart:convert';
import 'dart:io';

import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_import/envelo_import.dart';
import 'package:test/test.dart';

/// The fixtures are synthetic: invented merchants, amounts, account numbers
/// and ids, in the layouts of real exports (spec 0009, "Known layouts").
List<int> fixture(String name) => File('test/fixtures/$name').readAsBytesSync();

const eur = Currency.eur;

Statement lines(BankExportRead read) => switch (read) {
  BankExportLines(:final statement) => statement,
  _ => throw StateError('Expected lines, got $read'),
};

BankExportProblem problem(BankExportRead read) => switch (read) {
  BankExportFailed(:final problem) => problem,
  _ => throw StateError('Expected a failure, got $read'),
};

String summary(StatementLine line) =>
    '${line.date} ${line.amount.toDecimalString()}';

void main() {
  group('Crédit Mutuel (AC3, AC4)', () {
    final csv = lines(readBankExport(fixture('creditmutuel.csv'), eur));
    final money2003 = lines(
      readBankExport(fixture('creditmutuel-money2003.ofx'), eur),
    );
    final quicken2000 = lines(
      readBankExport(fixture('creditmutuel-quicken2000.ofx'), eur),
    );

    test('reads every line of the CSV, oldest first', () {
      expect(csv.lines, hasLength(36));
      expect(csv.notRead, 0);
      final first = csv.lines.first;
      expect(first.date, CalendarDate(2026, 9, 1));
      expect(first.amount, const Money(-85000, eur));
      expect(
        first.label,
        'PRLV SEPA FONCIA GESTION LOCATIVE ECH/010926 ID EMETTEUR/FR45ZZZ111111',
      );
      // Credits come from the Crédit column, positive.
      final salary = csv.lines.firstWhere((l) => l.label.contains('SALAIRE'));
      expect(salary.amount, const Money(241000, eur));
    });

    test('decodes Windows-1252 (R4)', () {
      final bytes = encodeWindows1252(
        'Date;Libellé;Débit;Crédit\r\n'
        '13/11/2026;CAFÉ DE LA GARE 5 € OFFERT;-4,50;\r\n',
      );
      final line = lines(readBankExport(bytes, eur)).lines.single;
      expect(line.label, 'CAFÉ DE LA GARE 5 € OFFERT');
      expect(line.amount, const Money(-450, eur));
    });

    test('the two OFX variants give the same lines as the CSV (R6)', () {
      for (final ofx in [money2003, quicken2000]) {
        expect(ofx.lines.map(summary), csv.lines.map(summary));
        for (final (i, line) in ofx.lines.indexed) {
          // OFX NAME is cut at 32 characters.
          expect(csv.lines[i].label, startsWith(line.label));
          expect(line.label.length, lessThanOrEqualTo(32));
          expect(line.bankId, isNotNull);
          expect(line.type, line.amount.isNegative ? 'DEBIT' : 'CREDIT');
        }
        expect(ofx.currencyCode, 'EUR');
        expect(ofx.accountId, isNotNull);
        expect(ofx.start, CalendarDate(2026, 9, 1));
        expect(ofx.end, CalendarDate(2026, 11, 30));
      }
    });

    test('a CSV and an OFX of the same account count each line once (R3)', () {
      final merged = mergeStatements([money2003, csv]);
      expect(merged, hasLength(36));
      expect(merged.first.label, csv.lines.first.label);
      expect(merged.first.bankId, money2003.lines.first.bankId);
    });

    test('matches labels whatever their punctuation', () {
      final ofxLine = StatementLine(
        date: CalendarDate(2026, 11, 2),
        amount: const Money(-3000, eur),
        label: 'VIR.INST.CLUB DE SPORT',
      );
      final csvLine = StatementLine(
        date: CalendarDate(2026, 11, 2),
        amount: const Money(-3000, eur),
        label: 'VIR INST CLUB DE SPORT ADHESION',
      );
      final merged = mergeStatements([
        Statement(lines: [ofxLine]),
        Statement(lines: [csvLine]),
      ]);
      expect(merged.single.label, csvLine.label);
    });

    test('keeps identical lines of one file', () {
      final twice = Statement(lines: [csv.lines.first, csv.lines.first]);
      expect(mergeStatements([twice]), hasLength(2));
    });
  });

  group('BoursoBank (AC24)', () {
    final csv = lines(readBankExport(fixture('boursobank.csv'), eur));
    final ofx = lines(readBankExport(fixture('boursobank.ofx'), eur));

    test('takes the first Solde column as the amount', () {
      expect(csv.lines, hasLength(13));
      // Newest first, as in the file.
      expect(csv.lines.first.date, CalendarDate(2026, 11, 25));
      expect(csv.lines.first.amount, const Money(198000, eur));
      final netflix = csv.lines.last;
      expect(netflix.amount, const Money(-1349, eur));
      expect(netflix.label, 'PRLV SEPA NETFLIX.COM');
    });

    test('gives the merchant and the categories (R11, R17)', () {
      final engie = csv.lines.firstWhere((l) => l.label == 'PRLV SEPA ENGIE');
      expect(engie.merchant, 'Engie');
      expect(engie.category, 'Energie (électricité, gaz, fuel, chauffage…)');
      expect(engie.parentCategory, 'Logement');
    });

    test('reads the OFX on one line, without signon, with a bad DTUSER', () {
      expect(ofx.lines.map(summary), csv.lines.map(summary));
      expect(ofx.currencyCode, 'EUR');
      expect(ofx.lines.every((l) => l.bankId != null), isTrue);
    });

    test('the same lines whatever the row order', () {
      final text = utf8.decode(fixture('boursobank.csv'));
      final rows = const LineSplitter().convert(text);
      final oldestFirst = [
        rows.first,
        ...rows.skip(1).toList().reversed,
      ].join('\n');
      final read = lines(readBankExportText(oldestFirst, eur));
      expect(read.lines.map(summary).toList().reversed, csv.lines.map(summary));
    });
  });

  group('files that give no line (R5, AC22)', () {
    test('balances only', () {
      expect(
        problem(readBankExport(fixture('balances-only.csv'), eur)),
        BankExportProblem.balancesOnly,
      );
      const ofx =
          '<OFX><BANKMSGSRSV1><STMTTRNRS><STMTRS><CURDEF>EUR</CURDEF>'
          '<LEDGERBAL><BALAMT>120.00</BALAMT><DTASOF>20261130</DTASOF>'
          '</LEDGERBAL></STMTRS></STMTTRNRS></BANKMSGSRSV1></OFX>';
      expect(
        problem(readBankExportText(ofx, eur)),
        BankExportProblem.balancesOnly,
      );
    });

    test('QIF, Excel and HTML are other formats', () {
      expect(
        problem(readBankExport(fixture('statement.qif'), eur)),
        BankExportProblem.otherFormat,
      );
      for (final bytes in [
        [0x50, 0x4B, 0x03, 0x04, 0x14, 0x00],
        [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1],
        utf8.encode('<html><table><tr><td>Date</td></tr></table></html>'),
      ]) {
        expect(
          problem(readBankExport(bytes, eur)),
          BankExportProblem.otherFormat,
        );
      }
    });

    test('anything else is unreadable', () {
      for (final text in ['', 'hello', 'CyberGestion\u0001\u0002binary']) {
        expect(
          problem(readBankExportText(text, eur)),
          BankExportProblem.unreadable,
        );
      }
    });

    test('another currency is refused', () {
      final ofx = utf8
          .decode(fixture('boursobank.ofx'))
          .replaceFirst('<CURDEF>EUR', '<CURDEF>USD');
      final read = readBankExportText(ofx, eur);
      expect(problem(read), BankExportProblem.otherCurrency);
      expect((read as BankExportFailed).currencyCode, 'USD');

      const csv =
          'Date;Libellé;Montant;Devise\n'
          '13/11/2026;COFFEE SHOP;-4,50;USD\n';
      expect(
        problem(readBankExportText(csv, eur)),
        BankExportProblem.otherCurrency,
      );
    });
  });

  group('rows left out (R9)', () {
    test('totals, balances, pending rows and zero amounts', () {
      const csv =
          'Date;Libellé;Montant;Statut\n'
          '03/11/2026;CARREFOUR MARKET;-87,35;Comptabilisé\n'
          '04/11/2026;LIDL;-12,00;En cours\n'
          '05/11/2026;SOLDE AU 05/11;1200,00;\n'
          '06/11/2026;FRAIS OFFERTS;0,00;\n'
          ';TOTAL;-99,35;\n'
          '07/11/2026;MONOPRIX;-5,10;Annulé\n';
      final read = lines(readBankExportText(csv, eur));
      expect(read.lines.single.label, 'CARREFOUR MARKET');
      expect(read.notRead, 5);
    });
  });

  group('mapping (R8, AC5)', () {
    test('an unknown CSV asks for its columns', () {
      final read = readBankExport(fixture('unknown-columns.csv'), eur);
      expect(read, isA<BankExportNeedsMapping>());
      final preview = (read as BankExportNeedsMapping).preview;
      expect(preview.reason, CsvMappingReason.columns);
      expect(preview.separator, ';');
      expect(preview.rows.first, [
        '03/11/2026',
        'CARREFOUR MARKET LYON',
        '-87,35',
        '0,00',
      ]);
    });

    test('reads with the chosen mapping, and again from the saved one', () {
      final bytes = fixture('unknown-columns.csv');
      final preview =
          (readBankExport(bytes, eur) as BankExportNeedsMapping).preview;
      final mapping = CsvMapping(
        separator: preview.separator,
        headerRow: 0,
        dateColumn: 0,
        labelColumn: 1,
        amountColumn: 2,
        dateOrder: DateOrder.dayFirst,
      );
      final read = lines(readBankExport(bytes, eur, mapping: mapping));
      expect(read.lines.map(summary), [
        '2026-11-03 -87.35',
        '2026-11-05 -15.99',
        '2026-11-26 2410.00',
      ]);

      final saved = CsvMapping.fromJson(
        jsonDecode(jsonEncode(mapping.toJson())),
      )!;
      final again = readBankExport(
        bytes,
        eur,
        savedMappings: {preview.key: saved},
      );
      expect(lines(again).lines, hasLength(3));
    });

    test('a file read can be previewed to change its columns (R31)', () {
      final text = decodeBankText(fixture('creditmutuel.csv'));
      final preview = previewCsv(text)!;
      expect(preview.header.first, 'Date');
      expect(preview.rows, hasLength(5));
      expect(preview.proposed?.debitColumn, 2);
      expect(preview.proposed?.creditColumn, 3);
      expect(preview.proposed?.labelColumn, 4);
      expect(previewCsv('just one line'), isNull);
    });

    test('dates that fit both orders are confirmed by the person (R7)', () {
      const csv =
          'Date;Libellé;Montant\n'
          '05/06/2026;CARREFOUR MARKET;-87,35\n'
          '05/06/2026;LIDL;-12,00\n';
      final read = readBankExportText(csv, eur);
      final preview = (read as BankExportNeedsMapping).preview;
      expect(preview.reason, CsvMappingReason.dateOrder);
      expect(preview.proposed?.dateOrder, DateOrder.dayFirst);
    });

    test('contiguous dates decide the order (R7)', () {
      final rows = [
        for (var day = 3; day <= 12; day++)
          '${day.toString().padLeft(2, '0')}/11/2026;SHOP $day;-1,00',
      ];
      final read = lines(
        readBankExportText('Date;Libellé;Montant\n${rows.join('\n')}', eur),
      );
      expect(read.lines.first.date, CalendarDate(2026, 11, 3));
      expect(read.lines.last.date, CalendarDate(2026, 11, 12));
    });
  });

  test('every Crédit Mutuel CSV option gives the same lines (AC23)', () {
    final canonical = lines(readBankExport(fixture('creditmutuel.csv'), eur))
        .lines;
    final expected = canonical.map((l) => '${summary(l)} ${l.label}').toList();
    var files = 0;
    for (final dayFirst in [true, false]) {
      for (final separator in [';', ',', ':', '\t']) {
        for (final twoColumns in [true, false]) {
          for (final comma in [true, false]) {
            final text = _export(
              canonical,
              dayFirst: dayFirst,
              separator: separator,
              twoColumns: twoColumns,
              decimalComma: comma,
            );
            for (final (encoding, bytes) in [
              ('1252 CRLF', encodeWindows1252(text)),
              ('UTF-8 LF', utf8.encode(text.replaceAll('\r\n', '\n'))),
              ('UTF-8 BOM', [0xEF, 0xBB, 0xBF, ...utf8.encode(text)]),
            ]) {
              files++;
              final read = readBankExport(bytes, eur);
              final label =
                  '$encoding, ${dayFirst ? 'dd/mm' : 'mm/dd'}, '
                  '"$separator", ${twoColumns ? 'debit/credit' : 'one amount'}, '
                  '${comma ? 'comma' : 'point'}';
              expect(read, isA<BankExportLines>(), reason: label);
              expect(
                lines(read).lines.map((l) => '${summary(l)} ${l.label}'),
                expected,
                reason: label,
              );
            }
          }
        }
      }
    }
    expect(files, 96);
  });
}

/// The lines as Crédit Mutuel's CSV export writes them with the given
/// options (spec 0009, "Known layouts").
String _export(
  List<StatementLine> lines, {
  required bool dayFirst,
  required String separator,
  required bool twoColumns,
  required bool decimalComma,
}) {
  String amount(Money money) {
    var text = money.toDecimalString();
    if (decimalComma) text = text.replaceAll('.', ',');
    return decimalComma && separator == ',' ? '"$text"' : text;
  }

  String date(CalendarDate d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return dayFirst ? '$dd/$mm/${d.year}' : '$mm/$dd/${d.year}';
  }

  final header = twoColumns
      ? ['Date', 'Date de valeur', 'Débit', 'Crédit', 'Libellé']
      : ['Date', 'Date de valeur', 'Montant', 'Libellé'];
  final rows = [
    header.join(separator),
    for (final line in lines)
      [
        date(line.date),
        date(line.date),
        if (twoColumns) ...[
          line.amount.isNegative ? amount(line.amount) : '',
          line.amount.isNegative ? '' : amount(line.amount),
        ] else
          amount(line.amount),
        line.label,
      ].join(separator),
  ];
  return '${rows.join('\r\n')}\r\n';
}
