// Spec 0012: the Notifications page, scheduling with a fake phone, the
// envelope alerts after automatic payments, and taps.
import 'package:envelo/src/app.dart';
import 'package:envelo/src/data/providers.dart';
import 'package:envelo/src/notifications/notification_scheduler.dart';
import 'package:envelo/src/routing/router.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// [text] with the no-break spaces of French amounts as plain spaces.
String plain(String? text) => (text ?? '').replaceAll(RegExp('[  ]'), ' ');

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(EnveloApp)));

Future<void> openNotifications(WidgetTester tester) async {
  await openSettingsFromHome(tester, 'Réglages');
  await tapVisible(tester, find.text('Notifications'));
}

Finder switchTile(String title) => find.widgetWithText(SwitchListTile, title);

bool switchValue(WidgetTester tester, String title) =>
    tester.widget<SwitchListTile>(switchTile(title)).value;

/// Envelo goes to the background, as when the phone's settings open, and
/// comes back.
Future<void> resumeApp(WidgetTester tester) async {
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

const on = {'notifications.enabled': true};

Future<String> envelopeId(WidgetTester tester, TestApp app, String name) async {
  final snapshot = await tester.runAsync(app.repository.loadSnapshot);
  return snapshot!.data.envelopes.singleWhere((e) => e.name == name).id;
}

void main() {
  testWidgets('AC1: the row says Off; the page has only the main switch', (
    tester,
  ) async {
    setLargeScreen(tester);
    final app = await pumpApp(tester, plan: samplePlan());
    await openSettingsFromHome(tester, 'Réglages');
    expect(find.widgetWithText(ListTile, 'Désactivées'), findsOneWidget);

    await tapVisible(tester, find.text('Notifications'));
    expect(find.text('Notifications'), findsNWidgets(2));
    expect(
      find.text(
        'Envoyées par Envelo depuis votre téléphone, jamais depuis un '
        'serveur.',
      ),
      findsOneWidget,
    );
    expect(switchValue(tester, 'Notifications'), isFalse);
    expect(find.text('Prélèvements à venir'), findsNothing);
    expect(find.text('Heure'), findsNothing);
    // AC9: nothing asked, nothing scheduled until turned on.
    expect(app.notifications.permissionRequests, 0);
    expect(app.notifications.scheduled, isEmpty);
  });

  testWidgets('AC2, R4: turning on asks the permission and schedules', (
    tester,
  ) async {
    setLargeScreen(tester);
    final app = await pumpApp(tester, plan: samplePlan());
    await openNotifications(tester);

    await tapVisible(tester, switchTile('Notifications'));

    expect(app.notifications.permissionRequests, 1);
    expect(switchValue(tester, 'Notifications'), isTrue);
    // The three kinds, all on; the day before; 9:00.
    for (final kind in [
      'Prélèvements à venir',
      'Enveloppes bientôt à sec',
      'Abonnements',
    ]) {
      await tester.scrollUntilVisible(switchTile(kind), 200);
      expect(switchValue(tester, kind), isTrue, reason: kind);
    }
    await tester.scrollUntilVisible(find.text('Heure'), 200);
    final when = tester.widget<SegmentedButton<PaymentNoticeDay>>(
      find.byType(SegmentedButton<PaymentNoticeDay>),
    );
    expect(when.selected, {PaymentNoticeDay.dayBefore});
    expect(find.text('La veille'), findsOneWidget);
    expect(find.text('Le jour même'), findsOneWidget);
    expect(find.text('Heure'), findsOneWidget);
    expect(find.text('09:00'), findsOneWidget);

    // Netflix, 15.99 € on 5 January, announced the day before at 9:00.
    final (at, message) = app.notifications.scheduled.single;
    expect(at, DateTime(2027, 1, 4, 9));
    expect(message.channel, NotificationChannel.upcomingPayments);
    expect(plain(message.title), 'Netflix demain : 15,99 €');
    expect(
      plain(message.body),
      'Depuis Abonnements TV · 84,01 € restants après',
    );
    expect(message.payload, Routes.recurring);
    // R9: the channels are named as the switches; spec 0015, R17: the
    // fourth one as the weekly summary.
    expect(app.notifications.channels, {
      NotificationChannel.upcomingPayments: 'Prélèvements à venir',
      NotificationChannel.envelopes: 'Enveloppes bientôt à sec',
      NotificationChannel.subscriptions: 'Abonnements',
      NotificationChannel.weeklySummary: 'Résumé de la semaine',
    });

    // Settings says On, and the pace (spec 0015, R6).
    await tester.scrollUntilVisible(find.byTooltip('Retour'), -400);
    await tester.tap(find.byTooltip('Retour'));
    await settle(tester);
    expect(
      find.widgetWithText(ListTile, 'Activées · Chaque jour'),
      findsOneWidget,
    );
  });

  testWidgets('AC2: refused, the switch goes back off with the message', (
    tester,
  ) async {
    setLargeScreen(tester);
    final app = await pumpApp(
      tester,
      plan: samplePlan(),
      notifications: FakeLocalNotifications(grants: false, permitted: false),
    );
    await openNotifications(tester);

    await tapVisible(tester, switchTile('Notifications'));

    expect(app.notifications.permissionRequests, 1);
    expect(switchValue(tester, 'Notifications'), isFalse);
    expect(
      find.text(
        'Les notifications sont bloquées pour Envelo. Autorisez-les dans '
        'les réglages du téléphone, puis réessayez.',
      ),
      findsOneWidget,
    );
    expect(find.text('Prélèvements à venir'), findsNothing);
    expect(app.notifications.scheduled, isEmpty);
    expect(app.preferences.getBool('notifications.enabled'), isNot(true));
  });

  testWidgets('#113: refused for good, the phone settings turn them on', (
    tester,
  ) async {
    setLargeScreen(tester);
    // Refused before: Android no longer asks and refuses at once.
    final app = await pumpApp(
      tester,
      plan: samplePlan(),
      notifications: FakeLocalNotifications(grants: false, permitted: false),
    );
    await openNotifications(tester);
    await tapVisible(tester, switchTile('Notifications'));
    expect(switchValue(tester, 'Notifications'), isFalse);
    expect(find.textContaining('sont bloquées pour Envelo'), findsOneWidget);

    // The line offers the phone's settings.
    await tapVisible(tester, find.text('Ouvrir les réglages du téléphone'));
    expect(app.notifications.settingsOpens, 1);

    // Allowed there, back in Envelo: on, and scheduled.
    app.notifications.permitted = true;
    await resumeApp(tester);

    expect(switchValue(tester, 'Notifications'), isTrue);
    expect(find.textContaining('sont bloquées pour Envelo'), findsNothing);
    expect(find.text('Ouvrir les réglages du téléphone'), findsNothing);
    expect(app.preferences.getBool('notifications.enabled'), isTrue);
    expect(
      plain(app.notifications.scheduled.single.$2.title),
      'Netflix demain : 15,99 €',
    );
  });

  testWidgets('#113: back from the phone settings still refused, still off', (
    tester,
  ) async {
    setLargeScreen(tester);
    final app = await pumpApp(
      tester,
      plan: samplePlan(),
      notifications: FakeLocalNotifications(grants: false, permitted: false),
    );
    await openNotifications(tester);
    await tapVisible(tester, switchTile('Notifications'));
    await tapVisible(tester, find.text('Ouvrir les réglages du téléphone'));

    await resumeApp(tester);

    expect(switchValue(tester, 'Notifications'), isFalse);
    expect(find.textContaining('sont bloquées pour Envelo'), findsOneWidget);
    expect(app.notifications.scheduled, isEmpty);
    expect(app.preferences.getBool('notifications.enabled'), isNot(true));
  });

  testWidgets('permission removed in Android: off at the next start', (
    tester,
  ) async {
    setLargeScreen(tester);
    final app = await pumpApp(
      tester,
      plan: samplePlan(),
      preferences: on,
      notifications: FakeLocalNotifications(permitted: false),
    );
    expect(app.notifications.scheduled, isEmpty);
    expect(app.preferences.getBool('notifications.enabled'), isFalse);
    await openNotifications(tester);
    expect(switchValue(tester, 'Notifications'), isFalse);
    expect(find.textContaining('sont bloquées pour Envelo'), findsOneWidget);
    expect(find.text('Ouvrir les réglages du téléphone'), findsOneWidget);

    // #113: allowed again in Android's settings, back in Envelo: on again.
    app.notifications.permitted = true;
    await resumeApp(tester);
    expect(switchValue(tester, 'Notifications'), isTrue);
    expect(app.notifications.scheduled, hasLength(1));
  });

  testWidgets('AC4: on the day moves it to the 5th; the time moves the hour', (
    tester,
  ) async {
    setLargeScreen(tester);
    final app = await pumpApp(
      tester,
      plan: samplePlan(),
      preferences: {...on, 'notifications.time': 18 * 60 + 30},
    );
    // R4: scheduled at start, at the chosen time.
    expect(app.notifications.scheduled.single.$1, DateTime(2027, 1, 4, 18, 30));

    await openNotifications(tester);
    await tester.scrollUntilVisible(find.text('18:30'), 200);
    expect(find.text('18:30'), findsOneWidget);
    await tapVisible(tester, find.text('Le jour même'));

    final (at, message) = app.notifications.scheduled.single;
    expect(at, DateTime(2027, 1, 5, 18, 30));
    expect(plain(message.title), 'Netflix aujourd’hui : 15,99 €');
    expect(app.preferences.getString('notifications.noticeDay'), 'onTheDay');

    // The time row opens the time picker.
    await tapVisible(tester, find.text('Heure'));
    expect(find.byType(TimePickerDialog), findsOneWidget);
  });

  testWidgets('AC7: turning off cancels everything', (tester) async {
    setLargeScreen(tester);
    final app = await pumpApp(tester, plan: samplePlan(), preferences: on);
    expect(app.notifications.scheduled, hasLength(1));
    final cancels = app.notifications.cancels;

    await openNotifications(tester);
    await tapVisible(tester, switchTile('Notifications'));

    expect(app.notifications.cancels, greaterThan(cancels));
    expect(app.notifications.scheduled, isEmpty);
    expect(find.text('Prélèvements à venir'), findsNothing);
  });

  testWidgets('a kind switched off is not scheduled', (tester) async {
    setLargeScreen(tester);
    final app = await pumpApp(tester, plan: samplePlan(), preferences: on);
    await openNotifications(tester);
    await tapVisible(tester, switchTile('Prélèvements à venir'));
    expect(app.notifications.scheduled, isEmpty);
    expect(app.preferences.getBool('notifications.upcomingPayments'), isFalse);
  });

  testWidgets('AC7, R8: a change of budget schedules again', (tester) async {
    setLargeScreen(tester);
    final app = await pumpApp(tester, plan: samplePlan(), preferences: on);
    expect(app.notifications.scheduled, hasLength(1));

    // A phone plan committed until 30 December, paid on the 20th.
    final tv = await envelopeId(tester, app, 'Abonnements TV');
    await tester.runAsync(
      () => app.repository.saveRecurringRule(
        RecurringRuleDraft(
          name: 'Forfait',
          envelopeId: tv,
          frequency: RecurrenceFrequency.monthly,
          dayOfMonth: 20,
          startDate: d('2026-12-07'),
          prices: [Effective(d('2026-12-07'), eur(19.99))],
          kind: RecurringKind.subscription,
          commitmentEnd: d('2026-12-30'),
        ),
      ),
    );
    await settle(tester);

    final scheduled = {
      for (final (at, message) in app.notifications.scheduled)
        at: plain(message.title),
    };
    expect(scheduled, {
      DateTime(2026, 12, 19, 9): 'Forfait demain : 19,99 €',
      // 7 days before the end of the commitment (30 days before is past).
      DateTime(2026, 12, 23, 9): 'Forfait : fin d’engagement le 30 décembre',
      DateTime(2027, 1, 4, 9): 'Netflix demain : 15,99 €',
    });
    final reminder = app.notifications.scheduled
        .map((s) => s.$2)
        .singleWhere((m) => m.channel == NotificationChannel.subscriptions);
    expect(
      reminder.body,
      'Résiliez ou renégociez d’ici là si vous le souhaitez.',
    );
    expect(reminder.payload, Routes.subscriptions);
  });

  testWidgets('R11: the texts follow the app language', (tester) async {
    setLargeScreen(tester);
    final app = await pumpApp(
      tester,
      plan: samplePlan(),
      preferences: on,
      locale: 'en',
    );
    expect(
      plain(app.notifications.scheduled.single.$2.title),
      'Netflix tomorrow: €15.99',
    );
    expect(
      app.notifications.channels[NotificationChannel.envelopes],
      'Envelopes near the limit',
    );
  });

  group('R6: envelopes near the limit after automatic payments', () {
    /// A basket of 250 € in Courses (200 € allocated), from 8 December.
    Future<void> addBasket(TestApp app, WidgetTester tester) async {
      final groceries = await envelopeId(tester, app, 'Courses');
      await tester.runAsync(
        () => app.repository.saveRecurringRule(
          RecurringRuleDraft(
            name: 'Panier',
            envelopeId: groceries,
            frequency: RecurrenceFrequency.monthly,
            dayOfMonth: 8,
            startDate: d('2026-12-08'),
            prices: [Effective(d('2026-12-08'), eur(250))],
          ),
        ),
      );
    }

    Future<void> nextDay(WidgetTester tester, String date) async {
      TodayController.clock = () => d(date);
      containerOf(tester).read(todayProvider.notifier).refresh();
      await settle(tester);
    }

    testWidgets('AC5: posted at the start of the day, sent once', (
      tester,
    ) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan(), preferences: on);
      await addBasket(app, tester);
      await settle(tester);
      expect(app.notifications.shown, isEmpty);

      await nextDay(tester, '2026-12-08');

      final alert = app.notifications.shown.single;
      expect(alert.channel, NotificationChannel.envelopes);
      expect(plain(alert.title), 'Courses est dépassée de 50,00 €');
      expect(alert.payload, startsWith('/envelope/'));
      expect(
        app.preferences.getStringList(NotificationScheduler.notifiedKey),
        hasLength(1),
      );

      // The same alert again in the period is not sent again.
      final snapshot = await tester.runAsync(app.repository.loadSnapshot);
      final scheduler = containerOf(tester).read(notificationSchedulerProvider);
      final basket = snapshot!.data.transactions.singleWhere(
        (t) => t.description == 'Panier',
      );
      final before = BudgetData(
        currency: snapshot.data.currency,
        periodRule: snapshot.data.periodRule,
        envelopes: snapshot.data.envelopes,
        allocations: snapshot.data.allocations,
        transactions: [
          for (final t in snapshot.data.transactions)
            if (t.id != basket.id) t,
        ],
        recurringRules: snapshot.data.recurringRules,
      );
      await tester.runAsync(
        () => scheduler.afterAutomaticPosting(before, [
          basket,
        ], today: d('2026-12-08')),
      );
      expect(app.notifications.shown, hasLength(1));
    });

    testWidgets('a manual expense sends nothing', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan(), preferences: on);
      final snapshot = await tester.runAsync(app.repository.loadSnapshot);
      final groceries = snapshot!.data.envelopes.singleWhere(
        (e) => e.name == 'Courses',
      );
      await tester.runAsync(
        () => app.repository.addTransaction(
          date: testToday,
          amount: eur(250),
          envelopeId: groceries.id,
        ),
      );
      await settle(tester);
      expect(app.notifications.shown, isEmpty);
    });

    testWidgets('switched off, nothing is sent', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(
        tester,
        plan: samplePlan(),
        preferences: {...on, 'notifications.envelopes': false},
      );
      await addBasket(app, tester);
      await nextDay(tester, '2026-12-08');
      expect(app.notifications.shown, isEmpty);
    });

    testWidgets('older periods are forgotten', (tester) async {
      setLargeScreen(tester);
      final app = await pumpApp(
        tester,
        plan: samplePlan(),
        preferences: {
          ...on,
          NotificationScheduler.notifiedKey: [
            '2026-10-28|old|overspent',
            '2026-11-28|other|nearLimit',
          ],
        },
      );
      await addBasket(app, tester);
      await nextDay(tester, '2026-12-08');
      final kept = app.preferences.getStringList(
        NotificationScheduler.notifiedKey,
      )!;
      expect(kept, hasLength(2));
      expect(kept, contains('2026-11-28|other|nearLimit'));
      expect(kept.any((k) => k.startsWith('2026-10-28')), isFalse);
    });
  });

  group('R10: tapping a notification', () {
    testWidgets('a reminder opens Recurring at SUBSCRIPTIONS (spec 0018, '
        'R9, AC9)', (tester) async {
      // A phone-sized screen, and enough direct debits above the
      // subscriptions to push them below it.
      final app = await pumpApp(
        tester,
        plan: samplePlan(),
        preferences: on,
        seed: (repository) async {
          final snapshot = (await repository.loadSnapshot())!;
          final envelope = snapshot.data.envelopes.first.id;
          for (var day = 1; day <= 8; day++) {
            await repository.saveRecurringRule(
              RecurringRuleDraft(
                name: 'Prélèvement $day',
                envelopeId: envelope,
                frequency: RecurrenceFrequency.monthly,
                dayOfMonth: day,
                startDate: d('2026-01-01'),
                prices: [Effective(d('2026-01-01'), eur(10))],
              ),
            );
          }
          // Enough subscriptions for the group to reach the top.
          for (var day = 20; day <= 26; day++) {
            await repository.saveRecurringRule(
              RecurringRuleDraft(
                name: day == 20 ? 'Forfait' : 'Abonnement $day',
                envelopeId: envelope,
                kind: RecurringKind.subscription,
                frequency: RecurrenceFrequency.monthly,
                dayOfMonth: day,
                startDate: d('2026-01-01'),
                prices: [Effective(d('2026-01-01'), eur(day))],
                commitmentEnd: day == 20 ? d('2027-01-06') : null,
              ),
            );
          }
        },
      );
      final height =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;

      // Opened from the navigation: SUBSCRIPTIONS is below the screen.
      await tester.tap(navItem('Récurrents'));
      await settle(tester);
      expect(
        tester.getTopLeft(find.text('ABONNEMENTS')).dy,
        greaterThan(height),
      );

      // Opened from a reminder: it is at the top.
      app.notifications.tap(Routes.subscriptions);
      await settle(tester);
      final top = tester.getTopLeft(find.text('ABONNEMENTS')).dy;
      expect(top, lessThan(height / 3));
      expect(tester.getTopLeft(find.text('Forfait')).dy, lessThan(height));
    });

    testWidgets('upcoming payments open Recurring, even at start', (
      tester,
    ) async {
      setLargeScreen(tester);
      // Envelo started by the notification.
      await pumpApp(
        tester,
        plan: samplePlan(),
        preferences: on,
        notifications: FakeLocalNotifications()..launch = Routes.recurring,
      );
      final router = GoRouter.of(tester.element(find.byType(Navigator).first));
      expect(router.state.uri.path, Routes.recurring);
    });

    testWidgets('an envelope alert opens the envelope, above home', (
      tester,
    ) async {
      setLargeScreen(tester);
      final app = await pumpApp(tester, plan: samplePlan(), preferences: on);
      final snapshot = await tester.runAsync(app.repository.loadSnapshot);
      final groceries = snapshot!.data.envelopes.singleWhere(
        (e) => e.name == 'Courses',
      );
      app.notifications.tap(Routes.envelope(groceries.id));
      await settle(tester);
      expect(find.text('Courses'), findsWidgets);
      final router = GoRouter.of(tester.element(find.byType(Navigator).last));
      expect(router.state.uri.path, Routes.envelope(groceries.id));
      expect(router.canPop(), isTrue);
    });
  });
}
