// Screenshots of the main screens (spec 0001), compared with the images in
// docs/screenshots/. See docs/screenshots/README.md to update them.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_screens.dart';
import 'demo_budget.dart';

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
            await expectLater(
              await app.capture(),
              matchesGoldenFile(
                '../../docs/screenshots/$language/${brightness.name}/'
                '${screen.name}.png',
              ),
            );
          });
        }
      });
    }
  }
}
