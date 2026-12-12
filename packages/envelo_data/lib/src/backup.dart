import 'dart:convert';

import 'package:drift/drift.dart';

import 'database.dart';

/// Raised when a file is not an Envelo backup this version can read.
class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  final String message;

  @override
  String toString() => 'BackupFormatException: $message';
}

/// Full backups of the database as JSON, to keep a copy outside the device
/// or move to another one without sync.
///
/// Deleted rows (tombstones) are included, so a restored budget behaves
/// exactly like the original: deleted recurring occurrences are not posted
/// again.
class BackupService {
  BackupService(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final EnveloDatabase _db;
  final DateTime Function() _now;

  static const format = 'envelo-backup';

  /// Version of the backup file layout. Bump when it changes, and keep
  /// reading older versions. 2: payee rules, and the payee keys of incomes
  /// and recurring rules (spec 0009); a version 1 file has none of them.
  /// 3: the subscription flag, commitment end and renewal term of recurring
  /// rules (spec 0011); older files have none, so no subscription.
  /// 4: the kind of recurring rules in place of the subscription flag (spec
  /// 0018); a subscription of an older file stays one, the other rules
  /// become direct debits, never instalment plans.
  static const version = 4;

  late final List<_TableCodec> _codecs = [
    _TableCodec(_db.budgetSettingsTable, BudgetSettingsRow.fromJson),
    _TableCodec(_db.householdMembers, MemberRow.fromJson),
    _TableCodec(_db.incomes, IncomeRow.fromJson),
    _TableCodec(_db.incomeAmounts, IncomeAmountRow.fromJson),
    _TableCodec(_db.incomeOverrides, IncomeOverrideRow.fromJson),
    _TableCodec(_db.envelopes, EnvelopeRow.fromJson),
    _TableCodec(_db.allocations, AllocationRow.fromJson),
    _TableCodec(_db.transactions, TransactionRow.fromJson),
    _TableCodec(_db.recurringRules, RecurringRuleRow.fromJson),
    _TableCodec(_db.recurringPrices, RecurringPriceRow.fromJson),
    _TableCodec(_db.payeeRules, PayeeRuleRow.fromJson),
  ];

  /// The whole database as a JSON document.
  Future<String> export() => _db.transaction(() async {
    final tables = <String, Object>{};
    for (final codec in _codecs) {
      final rows = await _db.select(codec.table).get();
      tables[codec.table.actualTableName] = [
        for (final row in rows) (row as DataClass).toJson(),
      ];
    }
    return const JsonEncoder.withIndent('  ').convert({
      'format': format,
      'version': version,
      'schemaVersion': _db.schemaVersion,
      'exportedAt': _now().toUtc().toIso8601String(),
      'tables': tables,
    });
  });

  /// Replaces everything in the database with the backup in [json].
  ///
  /// Throws [BackupFormatException], leaving the database untouched, if the
  /// document is not a backup this version can read.
  Future<void> restore(String json) async {
    final Map<String, Object?> document;
    try {
      document = (jsonDecode(json) as Map).cast<String, Object?>();
    } on Object {
      throw const BackupFormatException('Not a JSON document');
    }
    if (document['format'] != format) {
      throw const BackupFormatException('Not an Envelo backup');
    }
    final fileVersion = document['version'];
    if (fileVersion is! int || fileVersion > version) {
      throw BackupFormatException(
        'Backup version $fileVersion is newer than this app',
      );
    }
    final tables = document['tables'];
    if (tables is! Map) {
      throw const BackupFormatException('Missing tables');
    }

    final decoded = <_TableCodec, List<Insertable<Object?>>>{};
    try {
      for (final codec in _codecs) {
        final rows = tables[codec.table.actualTableName] as List? ?? const [];
        decoded[codec] = [
          for (final row in rows)
            codec.fromJson(
              _upgradeRow(
                codec.table,
                (row as Map).cast<String, Object?>(),
                fileVersion,
              ),
            ),
        ];
      }
    } on Object catch (error) {
      throw BackupFormatException('Invalid rows: $error');
    }

    await _db.transaction(() async {
      for (final codec in _codecs) {
        await _db.delete(codec.table).go();
      }
      for (final MapEntry(key: codec, value: rows) in decoded.entries) {
        await _db.batch((batch) => batch.insertAll(codec.table, rows));
      }
    });
  }

  /// [row] of [table] in a backup of [fileVersion], with the values the
  /// later versions added.
  Map<String, Object?> _upgradeRow(
    TableInfo<Table, Object?> table,
    Map<String, Object?> row,
    int fileVersion,
  ) {
    // Version 3 added the subscriptions of recurring rules (spec 0011): an
    // older rule is not one. Version 4 replaced the flag by the kind (spec
    // 0018).
    if (fileVersion < 4 && table == _db.recurringRules) {
      final flag = row['isSubscription'];
      final isSubscription = fileVersion >= 3 && (flag == true || flag == 1);
      return {
        for (final MapEntry(:key, :value) in row.entries)
          if (key != 'isSubscription') key: value,
        'kind': isSubscription ? 'subscription' : 'directDebit',
      };
    }
    return row;
  }
}

class _TableCodec {
  _TableCodec(this.table, this.fromJson);

  final TableInfo<Table, Object?> table;
  final Insertable<Object?> Function(Map<String, Object?> json) fromJson;
}
