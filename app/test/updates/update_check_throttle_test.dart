import 'package:envelo/src/updates/update_check_throttle.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;
  var now = DateTime(2026, 12, 7, 9);

  UpdateCheckThrottle throttle() => UpdateCheckThrottle(prefs, now: () => now);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    now = DateTime(2026, 12, 7, 9);
  });

  test('is due when never checked', () {
    expect(throttle().isDue, isTrue);
  });

  test('waits a full day after a check, across restarts', () async {
    await throttle().markChecked();
    expect(throttle().isDue, isFalse);

    now = now.add(const Duration(hours: 23, minutes: 59));
    expect(throttle().isDue, isFalse);

    now = now.add(const Duration(minutes: 1));
    expect(throttle().isDue, isTrue);
  });

  test('is due if the clock went back', () async {
    await throttle().markChecked();
    now = now.subtract(const Duration(minutes: 5));
    expect(throttle().isDue, isTrue);
  });

  test('stores the time of the last check', () async {
    await throttle().markChecked();
    expect(
      prefs.getInt(UpdateCheckThrottle.lastCheckKey),
      now.millisecondsSinceEpoch,
    );
  });
}
