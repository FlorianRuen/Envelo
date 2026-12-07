import 'package:uuid/uuid.dart';

import 'calendar_date.dart';

/// Identifiers for Envelo records.
///
/// Records are created offline on several devices and merged later, so ids
/// are UUIDs, never database auto-increments.
abstract final class EnveloIds {
  static const _uuid = Uuid();

  /// Fixed namespace for ids derived by [occurrenceId]. Never change it:
  /// devices running different versions must derive the same ids.
  static const _occurrenceNamespace = '9571c4a5-2b07-4542-a5b6-ab9ff10dbb7c';

  /// A new random id (UUID v7, ordered by creation time).
  static String newId() => _uuid.v7();

  /// The id of the transaction a recurring rule produces on [dueDate].
  ///
  /// It is derived from its inputs (UUID v5), so two devices that post the
  /// same occurrence create the same record, and sync keeps only one.
  static String occurrenceId(String ruleId, CalendarDate dueDate) =>
      _uuid.v5(_occurrenceNamespace, '$ruleId/$dueDate');
}
