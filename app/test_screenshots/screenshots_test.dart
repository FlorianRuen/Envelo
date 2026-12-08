// Screenshots of the main screens (spec 0001), compared with the images in
// docs/screenshots/. See docs/screenshots/README.md to update them.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:envelo/src/app.dart';
import 'package:envelo/src/data/providers.dart';
import 'package:envelo/src/routing/router.dart';
import 'package:envelo/src/settings/app_settings.dart';
import 'package:envelo/src/updates/update_controller.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/updates/fakes.dart';
import 'demo_budget.dart';

/// A phone close to a Galaxy S26: 1080 × 2400 pixels at 2.625 (R1).
const _physicalSize = Size(1080, 2400);
const _pixelRatio = 2.625;

const _screenKey = ValueKey('screenshot');

void main() {
  for (final language in ['en', 'fr']) {
    for (final brightness in Brightness.values) {
      final theme = brightness.name;
      final demo = DemoBudget(language);

      Future<void> shoot(
        WidgetTester tester,
        String screen, {
        bool withBudget = true,
        Future<void> Function(_Screen app)? go,
      }) async {
        final app = await _pump(tester, demo, brightness, withBudget);
        if (go != null) await go(app);
        await expectLater(
          await app.capture(),
          matchesGoldenFile(
            '../../docs/screenshots/$language/$theme/$screen.png',
          ),
        );
      }

      group('$language $theme', () {
        testWidgets('onboarding', (tester) async {
          await shoot(tester, 'onboarding', withBudget: false);
        });

        testWidgets('home', (tester) async {
          await shoot(tester, 'home');
        });

        testWidgets('envelopes', (tester) async {
          await shoot(
            tester,
            'envelopes',
            go: (app) => app.go(Routes.envelopes),
          );
        });

        testWidgets('envelope', (tester) async {
          await shoot(
            tester,
            'envelope',
            go: (app) async {
              final id = await app.envelopeId(demo.groceries);
              await app.go(
                Uri(
                  path: Routes.transactions,
                  queryParameters: {'envelope': id},
                ).toString(),
              );
            },
          );
        });

        testWidgets('add-expense', (tester) async {
          await shoot(
            tester,
            'add-expense',
            go: (app) async {
              await tester.tap(find.byType(FloatingActionButton));
              await app.settle();
              await tester.enterText(
                find.byType(EditableText).first,
                language == 'fr' ? '23,40' : '23.40',
              );
              await tester.tap(find.widgetWithText(ChoiceChip, demo.groceries));
              await app.settle();
            },
          );
        });

        testWidgets('transactions', (tester) async {
          await shoot(
            tester,
            'transactions',
            go: (app) => app.go(Routes.transactions),
          );
        });

        testWidgets('recurring', (tester) async {
          await shoot(
            tester,
            'recurring',
            go: (app) => app.go(Routes.recurring),
          );
        });

        testWidgets('settings', (tester) async {
          await shoot(tester, 'settings', go: (app) => app.go(Routes.settings));
        });
      });
    }
  }
}

/// The app on a fresh in-memory database, with the demo budget when
/// [withBudget], on a phone-sized screen, in [brightness] (the app follows
/// the system theme, its default setting).
Future<_Screen> _pump(
  WidgetTester tester,
  DemoBudget demo,
  Brightness brightness,
  bool withBudget,
) async {
  tester.view
    ..physicalSize = _physicalSize
    ..devicePixelRatio = _pixelRatio;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

  // Tests draw shadows as outlines by default: real shadows here.
  debugDisableShadows = false;
  addTearDown(() => debugDisableShadows = true);

  TodayController.clock = () => demoToday;
  // A test outside test/, which the analyzer does not know.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'settings.locale': demo.language});
  final preferences = await SharedPreferences.getInstance();
  final database = EnveloDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
  final repository = BudgetRepository(database);
  // An empty folder for the updater, which clears old downloads after a
  // check.
  final updates = Directory.systemTemp.createTempSync('envelo_updates');
  addTearDown(() => updates.deleteSync(recursive: true));
  if (withBudget) {
    await tester.runAsync(() => demo.create(repository));
  }
  addTearDown(() => tester.runAsync(database.close));

  await tester.pumpWidget(
    RepaintBoundary(
      key: _screenKey,
      child: ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          databaseProvider.overrideWithValue(database),
          // Settings shows the update check as "up to date", without any
          // network access.
          updaterEnabledProvider.overrideWithValue(true),
          currentVersionProvider.overrideWithValue('0.1.0'),
          updateHttpClientProvider.overrideWithValue(
            fakeGithub(releaseJson('0.1.0')),
          ),
          updatePlatformProvider.overrideWithValue(
            FakeUpdatePlatform(directory: updates),
          ),
          updateClockProvider.overrideWithValue(
            () => DateTime(2026, 12, 12, 9),
          ),
        ],
        child: const EnveloApp(),
      ),
    ),
  );
  final screen = _Screen(tester, repository);
  await screen.settle();
  return screen;
}

class _Screen {
  _Screen(this.tester, this.repository);

  final WidgetTester tester;
  final BudgetRepository repository;

  /// Lets database queries (real async work) and animations finish, so
  /// that nothing is captured mid-animation.
  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
    }
  }

  Future<void> go(String location) async {
    GoRouter.of(tester.element(find.byType(Navigator).first)).go(location);
    await settle();
  }

  /// The whole screen in physical pixels (Flutter's own capture would give
  /// logical pixels).
  Future<ui.Image> capture() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(_screenKey),
    );
    final image = await tester.runAsync<ui.Image>(
      () => boundary.toImage(pixelRatio: _pixelRatio),
    );
    addTearDown(image!.dispose);
    return image;
  }

  Future<String> envelopeId(String name) async {
    final snapshot = await tester.runAsync(repository.loadSnapshot);
    return snapshot!.data.envelopes.singleWhere((e) => e.name == name).id;
  }
}
