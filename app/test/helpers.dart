import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:envelo/src/app.dart';
import 'package:envelo/src/features/home/notifications_invite.dart';
import 'package:envelo/src/data/providers.dart';
import 'package:envelo/src/notifications/local_notifications.dart';
import 'package:envelo/src/notifications/notification_scheduler.dart';
import 'package:envelo/src/settings/app_settings.dart';
import 'package:envelo/src/shell/floating_nav_bar.dart';
import 'package:envelo/src/widgets/amount_keypad.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_notifications.dart';

export 'fake_notifications.dart';

CalendarDate d(String iso) => CalendarDate.parse(iso);
Money eur(num amount) => Money((amount * 100).round(), Currency.eur);

/// "Today" in every widget test.
final testToday = d('2026-12-07');

/// The household from the product discussion, budget renewed on the 28th.
SetupPlan samplePlan({
  int periodStartDay = 28,
  num rent = 800,
  List<String> otherMembers = const [],
}) => SetupPlan(
  currency: Currency.eur,
  periodStartDay: periodStartDay,
  defaultEnvelopeName: 'Divers',
  members: [
    MemberDraft(
      name: 'Florian',
      incomes: [IncomeDraft(label: 'Salaire', amount: eur(2000), payDay: 28)],
    ),
    for (final name in otherMembers) MemberDraft(name: name),
  ],
  envelopes: [
    EnvelopeDraft(name: 'Loyer', allocation: eur(rent), icon: 'home'),
    EnvelopeDraft(name: 'Courses', allocation: eur(200), icon: 'groceries'),
    EnvelopeDraft(name: 'Abonnements TV', allocation: eur(100), icon: 'tv'),
  ],
  recurringRules: [
    RecurringRuleDraft(
      name: 'Netflix',
      envelopeName: 'Abonnements TV',
      frequency: RecurrenceFrequency.monthly,
      dayOfMonth: 5,
      prices: [Effective(d('2026-01-01'), eur(15.99))],
    ),
  ],
);

/// Device preferences that show the invitation to turn notifications on
/// (spec 0015), dismissed in every other test.
const showInvitation = {NotificationsInviteDismissedController.key: false};

class TestApp {
  TestApp(this.database, this.preferences, this.notifications);

  final EnveloDatabase database;
  final SharedPreferences preferences;
  final FakeLocalNotifications notifications;

  BudgetRepository get repository => BudgetRepository(database);
}

/// Starts the app on an in-memory database, optionally already set up with
/// [plan] then given more data by [seed], in [locale] (`null`: the phone's
/// language), with extra provider [overrides] and device [preferences].
///
/// Data written once the app runs can wait forever on the app's own
/// queries: [seed] writes it before.
///
/// The intro slides (spec 0006) count as seen, so that a fresh app opens on
/// Welcome; `preferences: {'intro.seen': false}` shows them. The invitation
/// to turn notifications on (spec 0015) counts as dismissed;
/// [showInvitation] shows it.
///
/// With a [locale], the phone is in that language too, in France or in the
/// United Kingdom: the quick start then suggests euros (spec 0003, R1).
Future<TestApp> pumpApp(
  WidgetTester tester, {
  SetupPlan? plan,
  String? locale = 'fr',
  List<Override> overrides = const [],
  Map<String, Object> preferences = const {},
  FakeLocalNotifications? notifications,
  Future<void> Function(BudgetRepository repository)? seed,
}) async {
  TodayController.clock = () => testToday;
  // 8:00 in the morning of the test's today.
  NotificationScheduler.clock = () =>
      DateTime(testToday.year, testToday.month, testToday.day, 8);
  final phone = notifications ?? FakeLocalNotifications();
  if (locale != null) {
    final phone = Locale(locale, locale == 'fr' ? 'FR' : 'GB');
    tester.platformDispatcher.localeTestValue = phone;
    tester.platformDispatcher.localesTestValue = [phone];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }
  SharedPreferences.setMockInitialValues({
    'settings.locale': ?locale,
    'intro.seen': true,
    // The invitation to turn notifications on (spec 0015) is dismissed:
    // its own tests show it.
    NotificationsInviteDismissedController.key: true,
    ...preferences,
  });
  final devicePreferences = await SharedPreferences.getInstance();
  final database = EnveloDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
  if (plan != null) {
    await tester.runAsync(() async {
      final repository = BudgetRepository(database);
      await repository.completeSetup(plan, today: testToday);
      await seed?.call(repository);
      await repository.postDueOccurrences(today: testToday);
    });
  }
  addTearDown(() => tester.runAsync(database.close));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(devicePreferences),
        databaseProvider.overrideWithValue(database),
        localNotificationsProvider.overrideWithValue(phone),
        ...overrides,
      ],
      child: const EnveloApp(),
    ),
  );
  await settle(tester);
  return TestApp(database, devicePreferences, phone);
}

/// Closes the app and opens it again, on the same database and device
/// preferences, with extra provider [overrides].
Future<void> restartApp(
  WidgetTester tester,
  TestApp app, {
  List<Override> overrides = const [],
}) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(app.preferences),
        databaseProvider.overrideWithValue(app.database),
        localNotificationsProvider.overrideWithValue(app.notifications),
        ...overrides,
      ],
      child: const EnveloApp(),
    ),
  );
  await settle(tester);
}

/// Lets database queries (real async work) and animations finish.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
  }
}

/// A text containing [plainText], or equal to it when [exact]. Text inside
/// the formatted amounts uses no-break spaces in French.
Finder findAmount(String plainText, {bool exact = false}) =>
    find.byWidgetPredicate((widget) {
      if (widget is! Text) return false;
      final text = (widget.data ?? widget.textSpan?.toPlainText() ?? '')
          .replaceAll(RegExp('[\u00A0\u202F]'), ' ');
      return exact ? text == plainText : text.contains(plainText);
    });

/// Scrolls [finder] into view in the first scrollable, then taps it.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await settle(tester);
}

/// Types [keys] on the amount keypad: digits, the separator ("," in French,
/// "." in English), "<" for delete.
Future<void> typeOnKeypad(WidgetTester tester, String keys) async {
  for (final key in keys.split('')) {
    await tester.tap(
      find.descendant(
        of: find.byType(AmountKeypad),
        matching: key == '<'
            ? find.byIcon(Icons.backspace_rounded)
            : find.text(key),
      ),
    );
  }
  await tester.pump();
}

/// A destination of the floating navigation bar, by its name.
Finder navItem(String label) => find.descendant(
  of: find.byType(FloatingNavBar),
  matching: find.byTooltip(label),
);

/// Opens Settings, from the button at the top of home.
Future<void> openSettingsFromHome(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip(label));
  await settle(tester);
}

void setLargeScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
}
