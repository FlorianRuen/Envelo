import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../settings/app_settings.dart';
import 'update_check_throttle.dart';

/// Whether Envelo looks for a new version once a day on its own (spec
/// 0020, ADR 0016). A device preference: not in the budget, not in
/// backups, not synced, erased by Reset everything (R8).
final automaticUpdateChecksProvider =
    NotifierProvider<AutomaticUpdateChecksController, AutomaticUpdateChecks>(
      AutomaticUpdateChecksController.new,
    );

@immutable
class AutomaticUpdateChecks {
  const AutomaticUpdateChecks({required this.on, required this.answered});

  /// Automatic checks are on: at most one a day, when the app starts (R2).
  final bool on;

  /// The person said yes or no, on slide 4 of the intro or in Settings: the
  /// question is not asked again on this phone (R3).
  final bool answered;
}

class AutomaticUpdateChecksController extends Notifier<AutomaticUpdateChecks> {
  /// `true` or `false` once answered; absent before.
  static const key = 'updates.automatic';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  AutomaticUpdateChecks build() {
    final answer = _prefs.getBool(key);
    if (answer != null) {
      return AutomaticUpdateChecks(on: answer, answered: true);
    }
    // No answer: off (R1), except on a phone that already checked under an
    // earlier version, which checked without asking (R7).
    return AutomaticUpdateChecks(
      on: _prefs.containsKey(UpdateCheckThrottle.lastCheckKey),
      answered: false,
    );
  }

  /// Stores the answer, from slide 4 or the switch in Settings.
  Future<void> set({required bool on}) async {
    state = AutomaticUpdateChecks(on: on, answered: true);
    await _prefs.setBool(key, on);
  }
}
