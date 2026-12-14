// Screenshots of the main screens (spec 0001), compared with the images in
// docs/screenshots/, and the copies shown in F-Droid clients (ADR 0015).
// See docs/screenshots/README.md to update them.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_screens.dart';
import 'demo_budget.dart';

/// The screens also shown in F-Droid clients, from the fastlane metadata
/// (ADR 0015), in this order: theme and screen, then the file's number.
const _fastlaneScreens = {
  ('light', 'home'): 1,
  ('light', 'envelopes'): 2,
  ('light', 'add-expense'): 3,
  ('light', 'recurring'): 4,
  ('light', 'reports'): 5,
  ('light', 'import-review'): 6,
  ('dark', 'home'): 7,
};

const _fastlaneLocales = {'en': 'en-US', 'fr': 'fr-FR'};

void main() {
  for (final language in ['en', 'fr']) {
    for (final brightness in Brightness.values) {
      final demo = DemoBudget(language);
      group('$language ${brightness.name}', () {
        for (final screen in screenCases(demo)) {
          testWidgets(screen.name, (tester) async {
            final app = await pumpEnvelo(
              tester,
              demo,
              brightness,
              withBudget: screen.withBudget,
              introSeen: !showsIntro(screen),
              notificationsInvite: showsNotificationsInvite(screen),
            );
            await screen.go?.call(app);
            final image = await app.capture();
            await expectLater(
              image,
              matchesGoldenFile(
                '../../docs/screenshots/$language/${brightness.name}/'
                '${screen.name}.png',
              ),
            );
            final number = _fastlaneScreens[(brightness.name, screen.name)];
            if (number != null) {
              await expectLater(
                image,
                matchesGoldenFile(
                  '../../fastlane/metadata/android/'
                  '${_fastlaneLocales[language]}/images/phoneScreenshots/'
                  '$number.png',
                ),
              );
            }
          });
        }
      });
    }
  }
}
