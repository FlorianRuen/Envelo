import 'package:drift/drift.dart';
import 'package:envelo_core/envelo_core.dart';

/// Stores a [CalendarDate] as ISO 8601 text (`2026-12-07`), which sorts
/// correctly and stays readable in backups.
class CalendarDateConverter extends TypeConverter<CalendarDate, String>
    with JsonTypeConverter2<CalendarDate, String, String> {
  const CalendarDateConverter();

  @override
  CalendarDate fromSql(String fromDb) => CalendarDate.parse(fromDb);

  @override
  String toSql(CalendarDate value) => value.toString();

  @override
  CalendarDate fromJson(String json) => CalendarDate.parse(json);

  @override
  String toJson(CalendarDate value) => value.toString();
}
