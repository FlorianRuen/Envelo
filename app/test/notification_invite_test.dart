// Spec 0015: the invitation to turn notifications on (Home and Settings),
// the pace on the Notifications page, and the grouped envelope alerts.
import 'package:envelo/src/app.dart';
import 'package:envelo/src/data/providers.dart';
import 'package:envelo/src/features/home/notifications_invite.dart';
import 'package:envelo/src/routing/router.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

final _card = find.text('Notifications are off');
final _cardText = find.text(
  'Envelo can tell you the day before a payment is taken, and when an '
  'envelope is over. From your phone, never from a server.',
);
final _cardBlocked = find.text(
  'Android blocks Envelo’s notifications. Allow them in the phone’s '
  'settings.',
);
final _openSettings = find.text('Open the phone’s settings');
final _turnedOn = find.textContaining(
  'Notifications on: the day before each payment, at 9:00',
);

/// The Turn on button of the card or of the Settings row.
Finder _turnOn() => find.ancestor(
  of: find.text('Turn on'),
  matching: find.byWidgetPredicate((widget) => widget is ButtonStyleButton),
);

Finder _row(String value) => find.widgetWithText(ListTile, value);

/// Envelo goes to the background, as when the phone's settings open, and
/// comes back.
Future<void> _resume(WidgetTester tester) async {
  for (final state in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await settle(tester);
}

Future<TestApp> _pump(
  WidgetTester tester, {
  Map<String, Object> preferences = const {},
  FakeLocalNotifications? notifications,
  Future<void> Function(BudgetRepository repository)? seed,
}) {
  setLargeScreen(tester);
  return pumpApp(
    tester,
    plan: samplePlan(),
    locale: 'en',
    preferences: {...showInvitation, ...preferences},
    notifications: notifications,
    seed: seed,
  );
}

Future<void> _settings(WidgetTester tester) async {
  await openSettingsFromHome(tester, 'Settings');
}

/// The id of the only recurring payment of [samplePlan], Netflix.
Future<String> _netflix(BudgetRepository repository) async =>
    (await repository.loadSnapshot())!.data.recurringRules.single.id;

void main() {
  group('the invitation on Home (R1 to R3)', () {
    testWidgets('AC1, AC11: shown, nothing asked until tapped', (tester) async {
      final app = await _pump(tester);
      expect(_card, findsOneWidget);
      expect(_cardText, findsOneWidget);
      expect(find.text('Not now'), findsOneWidget);
      expect(_turnOn(), findsOneWidget);
      expect(app.notifications.permissionRequests, 0);
      expect(app.notifications.scheduled, isEmpty);
    });

    testWidgets('AC1: Not now hides it for good', (tester) async {
      final app = await _pump(tester);
      await tapVisible(tester, find.text('Not now'));
      expect(_card, findsNothing);
      expect(
        app.preferences.getBool(NotificationsInviteDismissedController.key),
        isTrue,
      );
      expect(app.notifications.permissionRequests, 0);

      await restartApp(tester, app);
      expect(_card, findsNothing);
      // Settings still offers (R3, R6).
      await _settings(tester);
      expect(_row('Off'), findsOneWidget);
      expect(_turnOn(), findsOneWidget);
    });

    testWidgets('AC1: never with "Finish setting up"', (tester) async {
      await _pump(tester, preferences: {'finishSetup.active': true});
      expect(find.text('FINISH SETTING UP'), findsOneWidget);
      expect(_card, findsNothing);

      await tapVisible(tester, find.byTooltip('Hide'));
      expect(find.text('FINISH SETTING UP'), findsNothing);
      expect(_card, findsOneWidget);
    });

    testWidgets('AC1: not after they were turned on once', (tester) async {
      // Turned on in v0.5.0, then off.
      await _pump(tester, preferences: {'notifications.enabled': false});
      expect(_card, findsNothing);
    });

    testWidgets('AC1: not while they are on', (tester) async {
      await _pump(tester, preferences: {'notifications.enabled': true});
      expect(_card, findsNothing);
    });

    testWidgets('AC1: not without a recurring payment', (tester) async {
      await _pump(
        tester,
        seed: (repository) async =>
            repository.deleteRecurringRule(await _netflix(repository)),
      );
      expect(_card, findsNothing);
    });

    testWidgets('AC1: not with only an ended recurring payment', (
      tester,
    ) async {
      await _pump(
        tester,
        seed: (repository) async => repository.endRecurringRule(
          await _netflix(repository),
          endDate: d('2026-12-05'),
        ),
      );
      expect(_card, findsNothing);
    });

    testWidgets('AC1: not for a payment of an archived envelope', (
      tester,
    ) async {
      await _pump(
        tester,
        seed: (repository) async {
          final snapshot = await repository.loadSnapshot();
          final tv = snapshot!.data.envelopes.singleWhere(
            (e) => e.name == 'Abonnements TV',
          );
          await repository.archiveEnvelope(tv.id, on: d('2026-11-28'));
        },
      );
      expect(_card, findsNothing);
    });
  });

  group('Turn on (R4, R5)', () {
    testWidgets('AC2: granted, on with the defaults and the message', (
      tester,
    ) async {
      final app = await _pump(tester);
      await tapVisible(tester, _turnOn());

      expect(app.notifications.permissionRequests, 1);
      expect(_card, findsNothing);
      expect(_turnedOn, findsOneWidget);
      expect(app.preferences.getBool('notifications.enabled'), isTrue);
      // Every day, the day before, 9:00: Netflix on 5 January.
      final (at, message) = app.notifications.scheduled.single;
      expect(at, DateTime(2027, 1, 4, 9));
      expect(message.title, 'Netflix tomorrow: €15.99');

      // Settings says so.
      await _settings(tester);
      expect(_row('On · Every day'), findsOneWidget);
      expect(_turnOn(), findsNothing);
    });

    testWidgets('AC2: refused, the blocked line and the phone settings', (
      tester,
    ) async {
      final app = await _pump(
        tester,
        notifications: FakeLocalNotifications(grants: false, permitted: false),
      );
      await tapVisible(tester, _turnOn());

      expect(app.notifications.permissionRequests, 1);
      expect(_card, findsOneWidget);
      expect(_cardBlocked, findsOneWidget);
      expect(_openSettings, findsOneWidget);
      expect(_turnOn(), findsNothing);
      // Not opened on its own after a refusal.
      expect(app.notifications.settingsOpens, 0);
      expect(_turnedOn, findsNothing);
      expect(app.preferences.containsKey('notifications.enabled'), isFalse);
    });

    testWidgets('AC3: blocked, the card opens the phone settings; allowed '
        'there, on', (tester) async {
      final app = await _pump(
        tester,
        notifications: FakeLocalNotifications(grants: false, permitted: false),
      );
      await tapVisible(tester, _turnOn());
      await tapVisible(tester, _openSettings);
      // Android is not asked again: it would not show its dialog.
      expect(app.notifications.permissionRequests, 1);
      expect(app.notifications.settingsOpens, 1);

      // Back without allowing: nothing changes.
      await _resume(tester);
      expect(_cardBlocked, findsOneWidget);
      expect(_turnedOn, findsNothing);

      // Allowed there, back in Envelo.
      await tapVisible(tester, _openSettings);
      app.notifications.permitted = true;
      await _resume(tester);
      expect(_card, findsNothing);
      expect(_turnedOn, findsOneWidget);
      expect(app.preferences.getBool('notifications.enabled'), isTrue);
      expect(app.notifications.scheduled, hasLength(1));
    });
  });

  group('the Settings row (R6)', () {
    testWidgets('AC4: Off with Turn on; the rest of the row opens the page', (
      tester,
    ) async {
      final app = await _pump(
        tester,
        preferences: const {NotificationsInviteDismissedController.key: true},
      );
      await _settings(tester);
      expect(_row('Off'), findsOneWidget);
      expect(_turnOn(), findsOneWidget);

      await tapVisible(tester, find.text('Off'));
      expect(find.text('Notifications'), findsNWidgets(2));
      expect(app.notifications.permissionRequests, 0);
    });

    testWidgets('AC4: Turn on from the row; On · Every day', (tester) async {
      final app = await _pump(
        tester,
        preferences: const {NotificationsInviteDismissedController.key: true},
      );
      await _settings(tester);
      await tapVisible(tester, _turnOn());
      expect(app.notifications.permissionRequests, 1);
      expect(_row('On · Every day'), findsOneWidget);
      expect(_turnOn(), findsNothing);
      expect(_turnedOn, findsOneWidget);
    });

    testWidgets('AC3, AC4: blocked by the phone; Turn on opens its settings', (
      tester,
    ) async {
      final app = await _pump(
        tester,
        preferences: const {NotificationsInviteDismissedController.key: true},
        notifications: FakeLocalNotifications(grants: false, permitted: false),
      );
      await _settings(tester);
      await tapVisible(tester, _turnOn());
      expect(_row('Off · blocked by the phone'), findsOneWidget);
      expect(app.notifications.settingsOpens, 0);

      await tapVisible(tester, _turnOn());
      expect(app.notifications.permissionRequests, 1);
      expect(app.notifications.settingsOpens, 1);

      app.notifications.permitted = true;
      await _resume(tester);
      expect(_row('On · Every day'), findsOneWidget);
      expect(_turnedOn, findsOneWidget);
    });

    for (final (pace, value) in [
      ('weeklySummary', 'On · Weekly summary'),
      ('onlyWhatMatters', 'On · Only what matters'),
    ]) {
      testWidgets('AC4: $value', (tester) async {
        await _pump(
          tester,
          preferences: {
            'notifications.enabled': true,
            'notifications.pace': pace,
          },
        );
        await _settings(tester);
        expect(_row(value), findsOneWidget);
        expect(_turnOn(), findsNothing);
      });
    }
  });

  group('the pace on the Notifications page (R7)', () {
    Future<TestApp> openPage(WidgetTester tester) async {
      final app = await _pump(
        tester,
        preferences: const {'notifications.enabled': true},
      );
      await _settings(tester);
      await tapVisible(tester, find.text('Notifications'));
      return app;
    }

    testWidgets('AC5: Every day selected at first, with the three lines', (
      tester,
    ) async {
      await openPage(tester);
      expect(find.text('PACE'), findsOneWidget);
      final group = tester.widget<RadioGroup<NotificationPace>>(
        find.byType(RadioGroup<NotificationPace>),
      );
      expect(group.groupValue, NotificationPace.everyDay);
      for (final text in [
        'Every day',
        'At most one a day, only on the days with something to say.',
        'Weekly summary',
        'One on Monday: the week’s payments, reminders and envelopes to '
            'watch.',
        'Only what matters',
        'When an envelope will be over, and before a commitment ends. '
            'Nothing for ordinary payments.',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('AC5: the weekly summary hides When and reschedules', (
      tester,
    ) async {
      final app = await openPage(tester);
      expect(app.notifications.scheduled.single.$1, DateTime(2027, 1, 4, 9));
      await tester.scrollUntilVisible(find.text('WHEN'), 200);
      expect(find.text('WHEN'), findsOneWidget);

      await tapVisible(tester, find.text('Weekly summary'));

      expect(app.preferences.getString('notifications.pace'), 'weeklySummary');
      expect(find.text('WHEN'), findsNothing);
      expect(find.text('The day before'), findsNothing);
      await tester.scrollUntilVisible(find.text('Time'), 200);
      expect(find.text('Time'), findsOneWidget);
      // Mondays only, in their channel; Netflix on Tuesday 5 January in
      // the summary of Monday 4.
      final scheduled = app.notifications.scheduled;
      expect(scheduled, isNotEmpty);
      for (final (at, message) in scheduled) {
        expect(at.weekday, DateTime.monday);
        expect(message.channel, NotificationChannel.weeklySummary);
        expect(message.payload, Routes.home);
      }
      final january = scheduled.singleWhere(
        (s) => s.$1 == DateTime(2027, 1, 4, 9),
      );
      expect(january.$2.title, 'This week: 1 payment, €15.99');
      expect(january.$2.lines, ['Tue 5 · Netflix €15.99 · Abonnements TV']);

      // Back to Every day: When comes back.
      await tester.scrollUntilVisible(find.text('Every day'), -200);
      await tapVisible(tester, find.text('Every day'));
      expect(app.preferences.getString('notifications.pace'), 'everyDay');
      await tester.scrollUntilVisible(find.text('WHEN'), 200);
      expect(find.text('WHEN'), findsOneWidget);
      expect(
        app.notifications.scheduled.single.$2.title,
        'Netflix tomorrow: €15.99',
      );
    });

    testWidgets('AC5: only what matters reschedules', (tester) async {
      final app = await openPage(tester);
      await tapVisible(tester, find.text('Only what matters'));
      expect(
        app.preferences.getString('notifications.pace'),
        'onlyWhatMatters',
      );
      // Netflix leaves its envelope on track: nothing.
      expect(app.notifications.scheduled, isEmpty);
    });
  });

  group('envelope alerts of one posting (R10, R11, R15)', () {
    /// Two payments on 8 December that leave Courses (200 €) and Abonnements
    /// TV (100 €, Netflix 15.99 € taken) overspent: 250 € and 90 €.
    Future<void> addPayments(TestApp app, WidgetTester tester) async {
      final snapshot = await tester.runAsync(app.repository.loadSnapshot);
      String id(String name) =>
          snapshot!.data.envelopes.singleWhere((e) => e.name == name).id;
      for (final (name, envelope, amount) in [
        ('Panier', 'Courses', 250),
        ('Box', 'Abonnements TV', 90),
      ]) {
        await tester.runAsync(
          () => app.repository.saveRecurringRule(
            RecurringRuleDraft(
              name: name,
              envelopeId: id(envelope),
              frequency: RecurrenceFrequency.monthly,
              dayOfMonth: 8,
              startDate: d('2026-12-08'),
              prices: [Effective(d('2026-12-08'), eur(amount))],
            ),
          ),
        );
      }
    }

    Future<void> nextDay(WidgetTester tester) async {
      TodayController.clock = () => d('2026-12-08');
      ProviderScope.containerOf(tester.element(find.byType(EnveloApp)))
          .read(todayProvider.notifier)
          .refresh();
      await settle(tester);
    }

    testWidgets('AC9: one notification, opening the Envelopes screen', (
      tester,
    ) async {
      final app = await _pump(
        tester,
        preferences: const {'notifications.enabled': true},
      );
      await addPayments(app, tester);
      await nextDay(tester);

      final alert = app.notifications.shown.single;
      expect(alert.channel, NotificationChannel.envelopes);
      expect(alert.title, '2 envelopes need a look');
      expect(alert.lines, [
        'Courses is over by €50.00',
        'Abonnements TV is over by €5.99',
      ]);
      expect(alert.payload, Routes.envelopes);

      // AC10: tapping it opens the Envelopes screen.
      app.notifications.tap(alert.payload);
      await settle(tester);
      final router = GoRouter.of(tester.element(find.byType(Navigator).first));
      expect(router.state.uri.path, Routes.envelopes);
    });

    testWidgets('weekly summary: no alert', (tester) async {
      final app = await _pump(
        tester,
        preferences: const {
          'notifications.enabled': true,
          'notifications.pace': 'weeklySummary',
        },
      );
      await addPayments(app, tester);
      await nextDay(tester);
      expect(app.notifications.shown, isEmpty);
    });

    testWidgets('AC8: only what matters: overspent only', (tester) async {
      final app = await _pump(
        tester,
        preferences: const {
          'notifications.enabled': true,
          'notifications.pace': 'onlyWhatMatters',
        },
      );
      final snapshot = await tester.runAsync(app.repository.loadSnapshot);
      final groceries = snapshot!.data.envelopes
          .singleWhere((e) => e.name == 'Courses')
          .id;
      // 170 € of 200 €: near the limit, not sent.
      await tester.runAsync(
        () => app.repository.saveRecurringRule(
          RecurringRuleDraft(
            name: 'Panier',
            envelopeId: groceries,
            frequency: RecurrenceFrequency.monthly,
            dayOfMonth: 8,
            startDate: d('2026-12-08'),
            prices: [Effective(d('2026-12-08'), eur(170))],
          ),
        ),
      );
      await nextDay(tester);
      expect(app.notifications.shown, isEmpty);
    });
  });
}
