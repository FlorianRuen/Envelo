import 'package:shared_preferences/shared_preferences.dart';

/// Limits automatic update checks to one per [interval], across restarts.
class UpdateCheckThrottle {
  UpdateCheckThrottle(
    this._prefs, {
    DateTime Function() now = DateTime.now,
    this.interval = const Duration(days: 1),
  }) : _now = now;

  static const lastCheckKey = 'updates.lastCheck';

  final SharedPreferences _prefs;
  final DateTime Function() _now;
  final Duration interval;

  /// Whether the last successful check is at least [interval] old. Also true
  /// if the clock went back since, so a wrong date cannot block checks.
  bool get isDue {
    final last = _prefs.getInt(lastCheckKey);
    if (last == null) return true;
    final elapsed = _now().difference(
      DateTime.fromMillisecondsSinceEpoch(last),
    );
    return elapsed >= interval || elapsed.isNegative;
  }

  Future<void> markChecked() =>
      _prefs.setInt(lastCheckKey, _now().millisecondsSinceEpoch);
}
