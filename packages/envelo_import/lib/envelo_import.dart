/// Envelo bank export readers (ADR 0008, spec 0009): CSV and OFX files,
/// read on the device, turned into statement lines. Pure Dart: bytes in,
/// lines out, no I/O and no clock.
library;

export 'src/csv.dart'
    show CsvMapping, CsvMappingReason, CsvPreview, previewCsv, splitCsvLine;
export 'src/read.dart';
export 'src/statement.dart';
export 'src/text.dart'
    show decodeBankText, decodeWindows1252, encodeWindows1252;
export 'src/values.dart' show DateOrder;
