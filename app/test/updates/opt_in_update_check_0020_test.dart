// Spec 0020: the update check is opt-in, off by default. A fake GitHub
// records every request, so that "no network call" is checked as such.
import 'package:envelo/src/updates/automatic_checks.dart';
import 'package:envelo/src/updates/update_check_throttle.dart';
import 'package:envelo/src/updates/update_controller.dart';
import 'package:envelo/src/updates/update_service.dart';
import 'package:envelo/src/updates/update_tile.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';
import 'fakes.dart';

const _question =
    'Rechercher les nouvelles versions une fois par jour ? Envelo interroge '
    'alors GitHub, où ses versions sont publiées, et n’envoie rien d’autre. '
    'Elles ne passent pas par le store d’où vous l’avez peut-être installé.';
const _body =
    'Envelo est gratuit et open source. Il peut vous prévenir quand une '
    'nouvelle version sort et l’installer, sans passer par un store.';
const _welcome = 'Votre budget, une enveloppe à la fois';
const _switch = 'Vérifier automatiquement';

Finder _filled(String label) => find.widgetWithText(FilledButton, label);
Finder _outlined(String label) => find.widgetWithText(OutlinedButton, label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await settle(tester);
}

void main() {
  late List<Uri> requests;
  late DateTime now;

  setUp(() {
    requests = [];
    now = DateTime(2026, 12, 18, 9);
  });

  /// Calls for the list of releases: one per check.
  int checks() => requests.where((u) => u.path.endsWith('/releases')).length;

  List<Override> updater({bool enabled = true}) => [
    updaterEnabledProvider.overrideWithValue(enabled),
    currentVersionProvider.overrideWithValue('0.8.0'),
    updatePlatformProvider.overrideWithValue(FakeUpdatePlatform()),
    updateClockProvider.overrideWithValue(() => now),
    updateServiceProvider.overrideWithValue(
      UpdateService(fakeGithub(releaseJson('0.8.0'), requests: requests)),
    ),
  ];

  /// From the first slide to the last, with "Next".
  Future<void> toLastSlide(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await _tap(tester, _filled('Suivant'));
    }
    expect(find.text('Libre et à jour'), findsOneWidget);
  }

  /// Welcome, then the three steps of the quick start, to Home.
  Future<void> quickStart(WidgetTester tester) async {
    expect(find.text(_welcome), findsOneWidget);
    await _tap(tester, _filled('Commencer'));
    await tester.enterText(find.byType(TextField).at(0), 'Marie');
    await tester.enterText(find.byType(TextField).at(1), '2400');
    await settle(tester);
    await _tap(tester, _filled('Suivant'));
    await _tap(tester, _filled('Suivant'));
    await _tap(tester, _filled('C’est parti'));
    expect(find.text('DISPONIBLE'), findsOneWidget);
  }

  Future<void> openUpdates(WidgetTester tester) async {
    await openSettingsFromHome(tester, 'Réglages');
    await tester.scrollUntilVisible(
      find.byType(UpdateTile).hitTestable(),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
  }

  bool switchValue(WidgetTester tester) => tester
      .widget<SwitchListTile>(find.widgetWithText(SwitchListTile, _switch))
      .value;

  testWidgets('AC2: slide 4 asks, with Not now and Turn on of the same size', (
    tester,
  ) async {
    await pumpApp(
      tester,
      preferences: {'intro.seen': false},
      overrides: updater(),
    );
    await toLastSlide(tester);

    expect(find.text(_body), findsOneWidget);
    expect(find.text(_question), findsOneWidget);
    expect(_filled('Continuer'), findsNothing);
    final notNow = tester.getSize(_outlined('Pas maintenant'));
    final turnOn = tester.getSize(_filled('Activer'));
    expect(notNow, turnOn);
    // Side by side, Not now first.
    expect(
      tester.getTopLeft(_outlined('Pas maintenant')).dx,
      lessThan(tester.getTopLeft(_filled('Activer')).dx),
    );
  });

  testWidgets('AC1, AC2, AC3: Turn on, no check during setup, one at the '
      'next launch, then at most one a day', (tester) async {
    final app = await pumpApp(
      tester,
      preferences: {'intro.seen': false},
      overrides: updater(),
    );
    await toLastSlide(tester);
    await _tap(tester, _filled('Activer'));
    expect(app.preferences.getBool(AutomaticUpdateChecksController.key), true);

    await quickStart(tester);
    expect(requests, isEmpty);

    // The next launch, the same day: the first check.
    now = now.add(const Duration(hours: 2));
    await restartApp(tester, app, overrides: updater());
    expect(checks(), 1);
    expect(find.text(_question), findsNothing);

    // Later that day: no new check.
    now = now.add(const Duration(hours: 3));
    await restartApp(tester, app, overrides: updater());
    expect(checks(), 1);

    // The day after.
    now = now.add(const Duration(days: 1));
    await restartApp(tester, app, overrides: updater());
    expect(checks(), 2);
  });

  testWidgets('AC1, AC2, AC5: Not now, never a check; Check works once and '
      'leaves the switch off', (tester) async {
    final app = await pumpApp(
      tester,
      preferences: {'intro.seen': false},
      overrides: updater(),
    );
    await toLastSlide(tester);
    await _tap(tester, _outlined('Pas maintenant'));
    expect(app.preferences.getBool(AutomaticUpdateChecksController.key), false);

    await quickStart(tester);
    now = now.add(const Duration(days: 1));
    await restartApp(tester, app, overrides: updater());
    expect(find.text(_question), findsNothing);
    expect(requests, isEmpty);

    await openUpdates(tester);
    expect(switchValue(tester), isFalse);
    expect(find.text('Une fois par jour, sur GitHub'), findsOneWidget);
    expect(
      find.text('Rechercher une nouvelle version sur GitHub'),
      findsOneWidget,
    );
    expect(requests, isEmpty);

    await _tap(tester, find.widgetWithText(TextButton, 'Rechercher'));
    expect(checks(), 1);
    expect(find.text('Envelo est à jour'), findsOneWidget);
    expect(switchValue(tester), isFalse);
    expect(app.preferences.getBool(AutomaticUpdateChecksController.key), false);
  });

  testWidgets('AC5: turning the switch on checks at once; off, no more '
      'checks', (tester) async {
    setLargeScreen(tester);
    final app = await pumpApp(
      tester,
      plan: samplePlan(),
      preferences: {AutomaticUpdateChecksController.key: false},
      overrides: updater(),
    );
    await openUpdates(tester);
    expect(switchValue(tester), isFalse);
    expect(requests, isEmpty);

    await _tap(tester, find.widgetWithText(SwitchListTile, _switch));
    expect(switchValue(tester), isTrue);
    expect(checks(), 1);
    expect(find.text('Envelo est à jour'), findsOneWidget);
    expect(app.preferences.getBool(AutomaticUpdateChecksController.key), true);

    await _tap(tester, find.widgetWithText(SwitchListTile, _switch));
    expect(switchValue(tester), isFalse);
    expect(app.preferences.getBool(AutomaticUpdateChecksController.key), false);
    now = now.add(const Duration(days: 2));
    await restartApp(tester, app, overrides: updater());
    expect(checks(), 1);
  });

  testWidgets('AC6: a phone that checked under v0.7.0 keeps checking, '
      'without being asked', (tester) async {
    setLargeScreen(tester);
    final app = await pumpApp(
      tester,
      plan: samplePlan(),
      preferences: {
        UpdateCheckThrottle.lastCheckKey: now
            .subtract(const Duration(days: 1))
            .millisecondsSinceEpoch,
      },
      overrides: updater(),
    );
    expect(checks(), 1);
    expect(find.text(_question), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    await openUpdates(tester);
    expect(switchValue(tester), isTrue);
    expect(
      app.preferences.containsKey(AutomaticUpdateChecksController.key),
      isFalse,
    );

    // The switch turns them off.
    await _tap(tester, find.widgetWithText(SwitchListTile, _switch));
    expect(switchValue(tester), isFalse);
    now = now.add(const Duration(days: 2));
    await restartApp(tester, app, overrides: updater());
    expect(checks(), 1);
  });

  testWidgets('AC4: without the updater, the new text and Continue', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      preferences: {'intro.seen': false},
      overrides: updater(enabled: false),
    );
    await toLastSlide(tester);
    expect(find.text(_body), findsOneWidget);
    expect(find.text(_question), findsNothing);
    expect(_outlined('Pas maintenant'), findsNothing);
    expect(_filled('Activer'), findsNothing);
    await _tap(tester, _filled('Continuer'));
    expect(find.text(_welcome), findsOneWidget);
    expect(
      app.preferences.containsKey(AutomaticUpdateChecksController.key),
      isFalse,
    );
    expect(requests, isEmpty);
  });

  testWidgets('at 200 % text, the answers stack, Turn on first', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(
      tester,
      preferences: {'intro.seen': false},
      overrides: updater(),
    );
    await toLastSlide(tester);
    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(_filled('Activer')).dy,
      lessThan(tester.getTopLeft(_outlined('Pas maintenant')).dy),
    );
  });
}
