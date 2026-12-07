import 'calendar_date.dart';

/// A value that applies from [from] onward, until a later change replaces it.
final class Effective<T> {
  const Effective(this.from, this.value);

  final CalendarDate from;
  final T value;

  @override
  bool operator ==(Object other) =>
      other is Effective<T> && other.from == from && other.value == value;

  @override
  int get hashCode => Object.hash(from, value);

  @override
  String toString() => 'Effective($from: $value)';
}

/// The history of a value that changes over time, such as an envelope's
/// allocation or a subscription's price.
///
/// Changing a value adds an entry instead of overwriting the old one, so past
/// periods keep the amounts they had.
final class EffectiveSchedule<T> {
  /// Builds a schedule from [changes], in any order. When two changes share a
  /// date, the one that comes last in [changes] wins.
  EffectiveSchedule(Iterable<Effective<T>> changes)
    : _changes = _sorted(changes);

  final List<Effective<T>> _changes;

  static List<Effective<T>> _sorted<T>(Iterable<Effective<T>> changes) {
    final indexed = changes.toList().asMap().entries.toList()
      ..sort((a, b) {
        final byDate = a.value.from.compareTo(b.value.from);
        return byDate != 0 ? byDate : a.key.compareTo(b.key);
      });
    return List.unmodifiable(indexed.map((entry) => entry.value));
  }

  bool get isEmpty => _changes.isEmpty;

  /// Changes sorted by date.
  List<Effective<T>> get changes => _changes;

  /// The value in force on [date], or `null` before the first change.
  T? valueAt(CalendarDate date) {
    T? result;
    for (final change in _changes) {
      if (change.from > date) break;
      result = change.value;
    }
    return result;
  }
}
