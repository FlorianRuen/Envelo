// The app with the demo budget on a phone-sized screen, and the screens of
// the screenshots (spec 0001), shared by the screenshot and large text
// tests of this folder.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:envelo/src/app.dart';
import 'package:envelo/src/data/providers.dart';
import 'package:envelo/src/features/home/notifications_invite.dart';
import 'package:envelo/src/features/recurring/recurring_editor.dart';
import 'package:envelo/src/notifications/local_notifications.dart';
import 'package:envelo/src/notifications/notification_scheduler.dart';
import 'package:envelo/src/routing/router.dart';
import 'package:envelo/src/settings/app_settings.dart';
import 'package:envelo/src/shell/floating_nav_bar.dart';
import 'package:envelo/src/widgets/amount_keypad.dart';
import 'package:envelo/src/widgets/large_amount_field.dart';
import 'package:envelo/src/updates/update_controller.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/fake_notifications.dart';
import '../test/updates/fakes.dart';
import 'demo_budget.dart';

/// A phone close to a Galaxy S26: 1080 × 2400 pixels at 2.625 (R1).
const _physicalSize = Size(1080, 2400);
const _pixelRatio = 2.625;

const _screenKey = ValueKey('screenshot');

/// One screen of the screenshots: its file name, whether it needs the
/// demo budget, and how to reach it from home.
typedef ScreenCase = ({
  String name,
  bool withBudget,
  Future<void> Function(EnveloScreen app)? go,
});

/// The screens of spec 0001, in [demo]'s language: the 8 of the first
/// list (the envelope's screen and the editors of spec 0008), Reports (spec
/// 0013), then each step of the quick start (spec 0003, AC10), the intro
/// slides (spec 0006, AC10), the Data and backup, Support and About pages
/// (spec 0014), the Import page and the review of a bank export (spec
/// 0009), and Recurring's Subscriptions view (spec 0011), and the
/// Notifications page, on (spec 0012), and Home with the invitation to
/// turn notifications on (spec 0015).
List<ScreenCase> screenCases(DemoBudget demo) => [
  (name: 'onboarding', withBudget: false, go: null),
  (name: 'home', withBudget: true, go: null),
  (name: 'home-notifications', withBudget: true, go: null),
  (name: 'envelopes', withBudget: true, go: (app) => app.go(Routes.envelopes)),
  (
    name: 'envelope',
    withBudget: true,
    go: (app) async =>
        app.go(Routes.envelope(await app.envelopeId(demo.groceries))),
  ),
  (
    name: 'envelope-editor',
    withBudget: true,
    go: (app) async {
      await app.go(Routes.envelope(await app.envelopeId(demo.groceries)));
      await app.tester.tap(find.text(demo.edit));
      await app.settle();
    },
  ),
  (
    name: 'add-expense',
    withBudget: true,
    go: (app) async {
      final tester = app.tester;
      await tester.tap(find.byType(MainActionButton));
      await app.settle();
      final separator = demo.language == 'fr' ? ',' : '.';
      for (final key in ['2', '3', separator, '4', '0']) {
        await tester.tap(
          find.descendant(
            of: find.byType(AmountKeypad),
            matching: find.text(key),
          ),
        );
      }
      await tester.tap(find.text(demo.groceries));
      await app.settle();
    },
  ),
  (
    name: 'transactions',
    withBudget: true,
    go: (app) => app.go(Routes.transactions),
  ),
  (name: 'recurring', withBudget: true, go: (app) => app.go(Routes.recurring)),
  (
    name: 'recurring-editor',
    withBudget: true,
    go: (app) async {
      await app.go(Routes.recurring);
      // Below the direct debits at a large text size.
      await app.tester.ensureVisible(find.text(demo.videoStreaming));
      await app.settle();
      await app.tester.tap(find.text(demo.videoStreaming));
      await app.settle();
    },
  ),
  (
    name: 'recurring-instalments',
    withBudget: true,
    go: (app) async {
      // A new plan (spec 0018): Washing machine, 400.00 € in 4 from today,
      // in Misc.
      final tester = app.tester;
      await app.go(Routes.recurring);
      await tester.tap(find.byTooltip(demo.newRecurring));
      await app.settle();
      Finder inEditor(Finder finder) =>
          find.descendant(of: find.byType(RecurringEditor), matching: finder);
      await tester.tap(inEditor(find.text(demo.instalmentsKind)));
      await app.settle();
      await tester.enterText(
        inEditor(find.byType(TextFormField)).first,
        demo.washingMachine,
      );
      await tester.enterText(
        find.descendant(
          of: find.byType(LargeAmountField),
          matching: find.byType(TextFormField),
        ),
        '400',
      );
      await tester.tap(inEditor(find.widgetWithText(ChoiceChip, '4')));
      await app.settle();
      final misc = inEditor(find.text(demo.misc));
      await tester.ensureVisible(misc);
      await app.settle();
      await tester.tap(misc);
      // Unfocused, the keyboard gone, at the top of the form.
      FocusManager.instance.primaryFocus?.unfocus();
      await app.settle();
      await tester.drag(
        inEditor(find.byType(SingleChildScrollView)).first,
        const Offset(0, 2000),
      );
      await app.settle();
    },
  ),
  (name: 'settings', withBudget: true, go: (app) => app.go(Routes.settings)),
  (
    name: 'notifications',
    withBudget: true,
    go: (app) async {
      await app.go(Routes.notifications);
      // Turned on, the permission granted by the fake phone.
      await app.tester.tap(find.byType(SwitchListTile).first);
      await app.settle();
    },
  ),
  (name: 'household', withBudget: true, go: (app) => app.go(Routes.household)),
  (name: 'reports', withBudget: true, go: (app) => app.go(Routes.reports)),
  (
    name: 'onboarding-you',
    withBudget: false,
    go: (app) => _quickStart(app, demo, steps: 1),
  ),
  (
    name: 'onboarding-period',
    withBudget: false,
    go: (app) => _quickStart(app, demo, steps: 2),
  ),
  (
    name: 'onboarding-envelopes',
    withBudget: false,
    go: (app) => _quickStart(app, demo, steps: 3),
  ),
  for (var slide = 1; slide <= 4; slide++)
    (
      name: 'intro-$slide',
      withBudget: false,
      go: (app) => _introSlide(app, demo, slide),
    ),
  (
    name: 'data-backup',
    withBudget: true,
    go: (app) => app.go(Routes.dataBackup),
  ),
  (name: 'support', withBudget: true, go: (app) => app.go(Routes.support)),
  (name: 'about', withBudget: true, go: (app) => app.go(Routes.about)),
  (name: 'import', withBudget: true, go: (app) => app.go(Routes.importSources)),
  (
    name: 'import-review',
    withBudget: true,
    go: (app) => _importReview(app, demo),
  ),
];

/// The review of a made-up bank export (spec 0009, R31).
Future<void> _importReview(EnveloScreen app, DemoBudget demo) async {
  await app.go(Routes.importBank);
  await app.tester.tap(find.text(demo.pasteContent));
  await app.settle();
  await app.tester.enterText(find.byType(TextField), demo.bankExport);
  await app.tester.tap(find.text(demo.read));
  await app.settle();
}

/// Whether [screen] shows the invitation to turn notifications on (spec
/// 0015): dismissed in every other screen, so that `home` does not change.
bool showsNotificationsInvite(ScreenCase screen) =>
    screen.name == 'home-notifications';

/// Whether [screen] is an intro slide: the app then opens on the slides
/// rather than on Welcome.
bool showsIntro(ScreenCase screen) => screen.name.startsWith('intro-');

/// From the first intro slide to [slide], with "Next", each picture at the
/// end of its animation.
Future<void> _introSlide(EnveloScreen app, DemoBudget demo, int slide) async {
  for (var i = 1; i < slide; i++) {
    await app.tester.tap(find.widgetWithText(FilledButton, demo.next));
    await app.settle();
  }
}

/// From Welcome to step [steps] of the quick start, with the demo
/// budget's first name and income, and the defaults for the rest.
Future<void> _quickStart(
  EnveloScreen app,
  DemoBudget demo, {
  required int steps,
}) async {
  final tester = app.tester;
  Future<void> tap(String label) async {
    final button = find.widgetWithText(FilledButton, label);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await app.settle();
  }

  await tap(demo.getStarted);
  await tester.enterText(find.byType(TextField).at(0), 'Alex');
  await tester.enterText(find.byType(TextField).at(1), '2400');
  // The keyboard is not part of the screenshot: no field keeps the focus.
  FocusManager.instance.primaryFocus?.unfocus();
  await app.settle();
  for (var step = 1; step < steps; step++) {
    await tap(demo.next);
  }
}

/// The app on a fresh in-memory database, with the demo budget when
/// [withBudget], on a phone-sized screen, in [brightness] (the app follows
/// the system theme, its default setting), with the system text size at
/// [textScale]. Without a budget, the app opens on Welcome, or on the intro
/// slides (spec 0006) when [introSeen] is false. Home invites to turn
/// notifications on (spec 0015) only when [notificationsInvite].
Future<EnveloScreen> pumpEnvelo(
  WidgetTester tester,
  DemoBudget demo,
  Brightness brightness, {
  required bool withBudget,
  bool introSeen = true,
  bool notificationsInvite = false,
  double textScale = 1,
}) async {
  tester.view
    ..physicalSize = _physicalSize
    ..devicePixelRatio = _pixelRatio;
  // A phone in France or in the United Kingdom: the welcome screen then
  // suggests euros, as the demo budget uses (spec 0003, R1).
  final phone = Locale(demo.language, demo.language == 'fr' ? 'FR' : 'GB');
  tester.platformDispatcher
    ..platformBrightnessTestValue = brightness
    ..textScaleFactorTestValue = textScale
    ..localeTestValue = phone
    ..localesTestValue = [phone];
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  // Tests draw shadows as outlines by default: real shadows here.
  debugDisableShadows = false;
  addTearDown(() => debugDisableShadows = true);

  TodayController.clock = () => demoToday;
  NotificationScheduler.clock = () =>
      DateTime(demoToday.year, demoToday.month, demoToday.day, 8);
  // A test outside test/, which the analyzer does not know.
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({
    'settings.locale': demo.language,
    'intro.seen': introSeen,
    NotificationsInviteDismissedController.key: !notificationsInvite,
  });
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
          // Notifications recorded, not shown (spec 0012).
          localNotificationsProvider.overrideWithValue(
            FakeLocalNotifications(),
          ),
          // An updater build: slide 4 asks about update checks (spec
          // 0020). Automatic checks are off, as on a new install, so
          // Settings shows the switch off and no check is made; a check
          // would not reach the network anyway.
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
  final screen = EnveloScreen(tester, repository);
  await screen.settle();
  return screen;
}

class EnveloScreen {
  EnveloScreen(this.tester, this.repository);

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
