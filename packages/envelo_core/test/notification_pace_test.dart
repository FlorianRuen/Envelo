// The pace of notifications (spec 0015): Every day, Weekly summary, Only
// what matters, and the grouping of envelope alerts, with the spec's
// examples.
import 'package:envelo_core/envelo_core.dart';
import 'package:test/test.dart';

CalendarDate d(String iso) => CalendarDate.parse(iso);
Money eur(num amount) => Money((amount * 100).round(), Currency.eur);

RecurringRule monthly(
  String name,
  num price,
  int day,
  String envelope, {
  String start = '2026-12-01',
  String? end,
  String? commitment,
  int? renewal,
}) => RecurringRule(
  id: name.toLowerCase(),
  name: name,
  envelopeId: envelope,
  frequency: RecurrenceFrequency.monthly,
  dayOfMonth: day,
  startDate: d(start),
  endDate: end == null ? null : d(end),
  prices: [Effective(d(start), eur(price))],
  kind: commitment != null
      ? RecurringKind.subscription
      : RecurringKind.directDebit,
  commitmentEnd: commitment == null ? null : d(commitment),
  renewalMonths: renewal,
);

Transaction spend(String id, String date, num amount, String envelope) =>
    Transaction(
      id: id,
      date: d(date),
      amount: eur(amount),
      envelopeId: envelope,
    );

final netflix = monthly('Netflix', 13.49, 5, 'subs');
final spotify = monthly(
  'Spotify',
  11.12,
  10,
  'subs',
  commitment: '2027-01-10',
  renewal: 12,
);
final phone = monthly(
  'Phone plan',
  19.99,
  8,
  'phone',
  commitment: '2027-06-12',
);
final gym = monthly('Gym', 29.90, 10, 'sport');

/// The budget of spec 0015's examples, on Saturday 5 December 2026:
/// Netflix is posted; Subscriptions has 28.49 € spent, Internet & phone
/// 6.00 €, Sport nothing, Groceries 278.40 €.
BudgetData budget({
  List<RecurringRule>? rules,
  List<RecurringRule> extraRules = const [],
  List<Transaction> extraTransactions = const [],
  List<Envelope> extraEnvelopes = const [],
  PeriodRule? periodRule,
}) => BudgetData(
  currency: Currency.eur,
  periodRule: periodRule ?? PeriodRule.firstOfMonth,
  envelopes: [
    const Envelope(id: 'subs', name: 'Subscriptions', sortOrder: 1),
    const Envelope(id: 'phone', name: 'Internet & phone', sortOrder: 2),
    const Envelope(id: 'sport', name: 'Sport', sortOrder: 3),
    const Envelope(id: 'food', name: 'Groceries', sortOrder: 4),
    const Envelope(id: 'misc', name: 'Misc', isDefault: true, sortOrder: 5),
    ...extraEnvelopes,
  ],
  allocations: [
    Allocation(envelopeId: 'subs', from: d('2026-01-01'), amount: eur(45)),
    Allocation(envelopeId: 'phone', from: d('2026-01-01'), amount: eur(25)),
    Allocation(envelopeId: 'sport', from: d('2026-01-01'), amount: eur(30)),
    Allocation(envelopeId: 'food', from: d('2026-01-01'), amount: eur(320)),
  ],
  transactions: [
    spend('music-box', '2026-12-01', 15, 'subs'),
    Transaction(
      id: EnveloIds.occurrenceId('netflix', d('2026-12-05')),
      date: d('2026-12-05'),
      amount: eur(13.49),
      envelopeId: 'subs',
      recurringRuleId: 'netflix',
    ),
    spend('router', '2026-12-02', 6, 'phone'),
    spend('market', '2026-12-03', 278.40, 'food'),
    ...extraTransactions,
  ],
  recurringRules: [
    ...(rules ?? [netflix, spotify, phone, gym]),
    ...extraRules,
  ],
);

const everyDay = NotificationSettings(enabled: true);
final weekly = everyDay.copyWith(pace: NotificationPace.weeklySummary);
final essential = everyDay.copyWith(pace: NotificationPace.onlyWhatMatters);
final onTheDay = everyDay.copyWith(noticeDay: PaymentNoticeDay.onTheDay);

List<ScheduledNotification> schedule(
  BudgetData data,
  NotificationSettings settings, {
  String today = '2026-12-05',
  ({int hour, int minute})? now,
}) => NotificationPlanner.toSchedule(data, settings, today: d(today), now: now);

List<DayNotification> days(
  BudgetData data,
  NotificationSettings settings, {
  String today = '2026-12-05',
}) => schedule(data, settings, today: today).cast<DayNotification>();

DayNotification on(List<DayNotification> days, String date) =>
    days.singleWhere((n) => n.date == d(date));

List<WeeklySummary> summaries(
  BudgetData data,
  NotificationSettings settings, {
  String today = '2026-12-05',
  ({int hour, int minute})? now,
}) => schedule(data, settings, today: today, now: now).cast<WeeklySummary>();

void main() {
  group('settings (R7, R8)', () {
    test('Every day at first, also for settings saved before the pace', () {
      expect(const NotificationSettings().pace, NotificationPace.everyDay);
      expect(everyDay.pace, NotificationPace.everyDay);
    });

    test('the pace is part of the settings', () {
      expect(weekly, isNot(everyDay));
      expect(weekly, everyDay.copyWith(pace: NotificationPace.weeklySummary));
      expect(weekly.hashCode, isNot(everyDay.hashCode));
      expect(weekly.copyWith(hour: 8).pace, NotificationPace.weeklySummary);
    });

    test('nothing while off, whatever the pace', () {
      for (final pace in NotificationPace.values) {
        final off = NotificationSettings(pace: pace);
        expect(schedule(budget(), off), isEmpty);
      }
    });

    test('Every day, all three kinds off: nothing scheduled', () {
      final none = everyDay.copyWith(
        upcomingPayments: false,
        envelopes: false,
        subscriptions: false,
      );
      for (final pace in NotificationPace.values) {
        expect(schedule(budget(), none.copyWith(pace: pace)), isEmpty);
      }
    });
  });

  group('Every day (R9)', () {
    test('one notification on 7, 9 and 11 December, as the examples', () {
      final planned = days(budget(), everyDay);
      expect(planned.map((n) => n.date), [
        d('2026-12-07'),
        d('2026-12-09'),
        d('2026-12-11'),
        // Spotify's reminder 7 days before 10 January.
        d('2027-01-03'),
      ]);
      for (final n in planned) {
        expect((n.hour, n.minute), (9, 0));
      }

      // "Phone plan tomorrow: 19.99 €", "From Internet & phone · 0.00 €
      // left after it, Internet & phone over by 0.99 €".
      final seventh = on(planned, '2026-12-07');
      expect(seventh.channel, NotificationChannel.upcomingPayments);
      expect(seventh.reminders, isEmpty);
      expect(seventh.onlyOverspent, isFalse);
      final payments = seventh.payments!;
      expect(payments.dueDate, d('2026-12-08'));
      expect(payments.isOnTheDay, isFalse);
      final phonePlan = payments.payments.single;
      expect(phonePlan.name, 'Phone plan');
      expect(phonePlan.dueDate, d('2026-12-08'));
      expect(phonePlan.amount, eur(19.99));
      expect(phonePlan.envelope.name, 'Internet & phone');
      expect(phonePlan.availableAfter, eur(-0.99));
      expect(phonePlan.overBy, eur(0.99));

      // "2 payments tomorrow: 41.02 €", "Gym 29.90 € · Spotify 11.12 €".
      final ninth = on(planned, '2026-12-09').payments!;
      expect(ninth.total, eur(41.02));
      expect(ninth.payments.map((p) => (p.name, p.amount)), [
        ('Gym', eur(29.90)),
        ('Spotify', eur(11.12)),
      ]);
      // No "Sport at 99 %" or "Subscriptions at 88 %" any more: a planned
      // payment never makes its envelope near the limit (spec 0019, R13).
      expect(ninth.payments[0].availableAfter, eur(0.10));
      expect(ninth.payments[0].overBy, isNull);
      expect(ninth.payments[1].availableAfter, eur(5.39));
      expect(ninth.payments[1].overBy, isNull);

      // "Spotify renews on January 10", alone.
      final eleventh = on(planned, '2026-12-11');
      expect(eleventh.payments, isNull);
      expect(eleventh.channel, NotificationChannel.subscriptions);
      final reminder = eleventh.reminders.single;
      expect(reminder.name, 'Spotify');
      expect(reminder.renews, isTrue);
      expect(reminder.commitmentEnd, d('2027-01-10'));
      expect(reminder.daysBefore, 30);
    });

    test('never two notifications the same day', () {
      for (final settings in [everyDay, onTheDay, essential]) {
        for (final today in ['2026-12-05', '2027-05-01', '2027-05-20']) {
          final dates = schedule(
            budget(),
            settings,
            today: today,
          ).map((n) => n.date).toList();
          expect(dates.toSet(), hasLength(dates.length));
        }
      }
    });

    test('on the day, the payments and a reminder of that day in one', () {
      // Spotify's commitment moved so that its reminder, 30 days before,
      // falls on 10 December, the day of Gym and Spotify.
      final data = budget(
        rules: [
          netflix,
          phone,
          gym,
          monthly(
            'Spotify',
            11.12,
            10,
            'subs',
            commitment: '2027-01-09',
            renewal: 12,
          ),
        ],
      );
      final tenth = on(days(data, onTheDay), '2026-12-10');
      // "Gym 29.90 € · Spotify 11.12 € · 1 subscription reminder".
      expect(tenth.channel, NotificationChannel.upcomingPayments);
      expect(tenth.payments!.isOnTheDay, isTrue);
      expect(tenth.payments!.payments.map((p) => p.name), ['Gym', 'Spotify']);
      expect(tenth.reminders.map((r) => r.name), ['Spotify']);
    });

    test('on the day, the payments posted today are still announced', () {
      final fifth = on(days(budget(), onTheDay), '2026-12-05');
      expect(fifth.payments!.payments.single.name, 'Netflix');
      expect(fifth.payments!.payments.single.availableAfter, eur(16.51));
    });

    test('several reminders the same day and no payment: one notification', () {
      final data = budget(
        extraRules: [monthly('Box', 9, 20, 'subs', commitment: '2027-01-10')],
      );
      final eleventh = on(days(data, everyDay), '2026-12-11');
      expect(eleventh.payments, isNull);
      expect(eleventh.reminders.map((r) => r.name), ['Box', 'Spotify']);
    });

    test('spring 2027: the phone plan reminders, alone or with Netflix', () {
      final may = days(budget(), everyDay, today: '2027-05-01');
      final thirteenth = on(may, '2027-05-13');
      expect(thirteenth.payments, isNull);
      expect(thirteenth.reminders.single.name, 'Phone plan');
      expect(thirteenth.reminders.single.daysBefore, 30);

      final june = days(budget(), everyDay, today: '2027-05-20');
      final fifth = on(june, '2027-06-05');
      expect(fifth.payments, isNull);
      expect(fifth.reminders.single.daysBefore, 7);

      final sameDay = on(
        days(budget(), onTheDay, today: '2027-05-20'),
        '2027-06-05',
      );
      expect(sameDay.payments!.payments.single.name, 'Netflix');
      expect(sameDay.reminders.single.name, 'Phone plan');
      expect(sameDay.channel, NotificationChannel.upcomingPayments);
    });

    test('a kind switched off is left out of the day', () {
      final noReminders = days(
        budget(),
        everyDay.copyWith(subscriptions: false),
      );
      expect(noReminders.map((n) => n.date), [
        d('2026-12-07'),
        d('2026-12-09'),
      ]);
      final noPayments = days(
        budget(),
        everyDay.copyWith(upcomingPayments: false),
      );
      expect(noPayments.map((n) => n.date), [d('2026-12-11'), d('2027-01-03')]);
    });

    test('a day whose time has passed today is left out', () {
      final data = budget();
      final morning = schedule(data, onTheDay, now: (hour: 8, minute: 59));
      expect(morning.first.date, d('2026-12-05'));
      final evening = schedule(data, onTheDay, now: (hour: 18, minute: 0));
      expect(evening.first.date, d('2026-12-08'));
      final atNine = schedule(data, onTheDay, now: (hour: 9, minute: 0));
      expect(atNine.first.date, d('2026-12-08'));
    });
  });

  group('Weekly summary (R11 to R13)', () {
    test('Monday 7 December, as the example', () {
      final planned = summaries(budget(), weekly);
      // 14 and 21 December have nothing to say; 4 January is past the 30
      // days (5 December to 3 January).
      expect(planned.map((s) => s.date), [d('2026-12-07'), d('2026-12-28')]);

      final first = planned.first;
      expect(first.channel, NotificationChannel.weeklySummary);
      expect((first.hour, first.minute), (9, 0));
      expect(first.weekEnd, d('2026-12-13'));
      // "This week: 3 payments, 61.01 €".
      expect(first.total, eur(61.01));
      expect(first.payments.map((p) => (p.dueDate, p.name, p.amount)), [
        (d('2026-12-08'), 'Phone plan', eur(19.99)),
        (d('2026-12-10'), 'Gym', eur(29.90)),
        (d('2026-12-10'), 'Spotify', eur(11.12)),
      ]);
      // "Internet & phone over by 0.99 €"; Gym and Spotify without an
      // ending (spec 0019, R13).
      expect(first.payments[0].overBy, eur(0.99));
      expect(first.payments[1].overBy, isNull);
      expect(first.payments[2].overBy, isNull);
      // "Spotify renews on January 10", dated Friday 11 December.
      expect(first.reminders.map((r) => (r.date, r.name, r.daysBefore)), [
        (d('2026-12-11'), 'Spotify', 30),
      ]);
      // As Home shows them on 5 December (spec 0019, R15): "Internet &
      // phone is over by 0.99 €", its phone plan set aside; "Groceries is
      // near the limit: 41.60 € left" (87 %). Subscriptions and Sport, whose
      // planned payments take most of them, are on track.
      expect(
        first.envelopes.map((e) => (e.envelope.name, e.status, e.available)),
        [
          ('Internet & phone', EnvelopeStatus.overspent, eur(-0.99)),
          ('Groceries', EnvelopeStatus.nearLimit, eur(41.60)),
        ],
      );
      expect(
        first.envelopes.first.period,
        BudgetPeriod(d('2026-12-01'), d('2026-12-31')),
      );
    });

    test('28 December: the reminder dated 3 January, no envelopes', () {
      final last = summaries(budget(), weekly).last;
      expect(last.date, d('2026-12-28'));
      expect(last.payments, isEmpty);
      expect(last.total, eur(0));
      expect(last.reminders.single.date, d('2027-01-03'));
      expect(last.reminders.single.daysBefore, 7);
      expect(last.envelopes, isEmpty);
    });

    test('no daily notification and no other Monday', () {
      final planned = schedule(budget(), weekly);
      expect(planned, everyElement(isA<WeeklySummary>()));
      for (final s in planned) {
        expect(s.date.weekday, DateTime.monday);
      }
    });

    test('the envelopes part is only in the first summary', () {
      // A payment every Tuesday-ish: the 15th and 22nd too, so that 14 and
      // 21 December are sent.
      final data = budget(
        extraRules: [
          monthly('Cloud', 2, 15, 'misc'),
          monthly('Paper', 3, 22, 'misc'),
        ],
      );
      final planned = summaries(data, weekly);
      expect(planned.map((s) => s.date), [
        d('2026-12-07'),
        d('2026-12-14'),
        d('2026-12-21'),
        d('2026-12-28'),
      ]);
      expect(planned.first.envelopes, isNotEmpty);
      for (final later in planned.skip(1)) {
        expect(later.envelopes, isEmpty);
      }
    });

    test(
      'a Monday whose time has passed is skipped; the next one is first',
      () {
        // Monday 7 December at 10:00.
        final planned = summaries(
          budget(),
          weekly,
          today: '2026-12-07',
          now: (hour: 10, minute: 0),
        );
        final first = planned.first;
        expect(first.date, d('2026-12-14'));
        // As Home shows them: Spotify, the phone plan and Gym are planned,
        // taken or not by Monday 14, so Subscriptions and Sport are on track
        // (ADR 0014).
        expect(first.envelopes.map((e) => (e.envelope.name, e.status)), [
          ('Internet & phone', EnvelopeStatus.overspent),
          ('Groceries', EnvelopeStatus.nearLimit),
        ]);
        // Before 9:00, Monday 7 is still sent.
        expect(
          summaries(
            budget(),
            weekly,
            today: '2026-12-07',
            now: (hour: 8, minute: 0),
          ).first.date,
          d('2026-12-07'),
        );
      },
    );

    test('a week running past the 30 days is counted to its Sunday', () {
      // From Tuesday 8 December, the last day is 6 January: Monday 4
      // January is in, and Netflix on Tuesday 5 January with it.
      final planned = summaries(budget(), weekly, today: '2026-12-08');
      expect(planned.last.date, d('2027-01-04'));
      expect(planned.last.payments.map((p) => p.name), [
        'Netflix',
        'Phone plan',
        'Gym',
        'Spotify',
      ]);
    });

    test('the kinds switched off are left out of the summary', () {
      final noReminders = summaries(
        budget(),
        weekly.copyWith(subscriptions: false),
      );
      expect(noReminders.map((s) => s.date), [d('2026-12-07')]);
      expect(noReminders.single.reminders, isEmpty);

      final noEnvelopes = summaries(
        budget(),
        weekly.copyWith(envelopes: false),
      );
      expect(noEnvelopes.first.envelopes, isEmpty);

      final noPayments = summaries(
        budget(),
        weekly.copyWith(upcomingPayments: false),
      );
      expect(noPayments.first.payments, isEmpty);
      expect(noPayments.first.reminders, isNotEmpty);
      expect(noPayments.first.envelopes, isNotEmpty);
    });

    test('archived envelopes are left out', () {
      final data = budget(
        extraEnvelopes: [
          Envelope(id: 'old', name: 'Old', archivedOn: d('2026-12-01')),
        ],
        extraRules: [monthly('Magazine', 5, 9, 'old')],
        extraTransactions: [spend('mag', '2026-12-02', 50, 'old')],
      );
      final first = summaries(data, weekly).first;
      expect(first.payments.map((p) => p.name), isNot(contains('Magazine')));
      expect(
        first.envelopes.map((e) => e.envelope.name),
        isNot(contains('Old')),
      );
    });

    test('a week across two periods: each payment in its own period', () {
      // Periods from the 25th; the week of Monday 21 December runs to
      // Sunday 27.
      final data = budget(
        periodRule: PeriodRule(25),
        rules: [
          monthly('Phone plan', 19.99, 22, 'phone'),
          monthly('Box', 20, 26, 'phone'),
        ],
      );
      final week = summaries(data, weekly, today: '2026-12-21').first;
      expect(week.date, d('2026-12-21'));
      // 6.00 + 19.99 in the period to 24 December: over by 0.99 €.
      expect(week.payments[0].overBy, eur(0.99));
      // The box is in the period from 25 December: 20.00 of 25.00 €, 5.00 €
      // left, no ending.
      expect(week.payments[1].availableAfter, eur(5));
      expect(week.payments[1].overBy, isNull);
      // The envelopes part is about the period of the Monday.
      expect(
        week.envelopes.every(
          (e) => e.period == BudgetPeriod(d('2026-11-25'), d('2026-12-24')),
        ),
        isTrue,
      );
    });
  });

  group('Only what matters (R15)', () {
    test('7 and 11 December as written, nothing on 9 December', () {
      final planned = days(budget(), essential);
      expect(planned.map((n) => n.date), [
        d('2026-12-07'),
        d('2026-12-11'),
        d('2027-01-03'),
      ]);
      // "Tomorrow, Internet & phone goes over by 0.99 €", "Phone plan
      // 19.99 €".
      final seventh = on(planned, '2026-12-07');
      expect(seventh.onlyOverspent, isTrue);
      expect(seventh.channel, NotificationChannel.upcomingPayments);
      final over = seventh.payments!.envelopesOver.single;
      expect(over.envelope.name, 'Internet & phone');
      expect(over.overBy, eur(0.99));
      expect(seventh.payments!.payments.map((p) => p.name), ['Phone plan']);
      expect(seventh.payments!.total, eur(19.99));
      // "Spotify renews on January 10".
      final eleventh = on(planned, '2026-12-11');
      expect(eleventh.payments, isNull);
      expect(eleventh.reminders.single.name, 'Spotify');
    });

    test('all the payments of that day in an envelope that goes over', () {
      // Sport, 30.00 €: Pool 20.00 € leaves it at 66 %, Yoga 15.00 € over.
      final data = budget(
        rules: [
          monthly('Pool', 20, 8, 'sport'),
          monthly('Yoga', 15, 8, 'sport'),
          monthly('Tea', 1, 8, 'food'),
        ],
      );
      final seventh = on(days(data, essential), '2026-12-07');
      expect(seventh.payments!.payments.map((p) => p.name), ['Pool', 'Yoga']);
      expect(seventh.payments!.total, eur(35));
      expect(seventh.payments!.envelopesOver.single.overBy, eur(5));
    });

    test('several envelopes the same day', () {
      final data = budget(rules: [phone, monthly('Pool', 35, 8, 'sport')]);
      final payments = on(days(data, essential), '2026-12-07').payments!;
      // "Tomorrow, 2 envelopes go over".
      expect(payments.envelopesOver.map((e) => (e.envelope.name, e.overBy)), [
        ('Sport', eur(5)),
        ('Internet & phone', eur(0.99)),
      ]);
      expect(payments.payments.map((p) => p.name), ['Pool', 'Phone plan']);
    });

    test('a payment that uses its envelope exactly in full sends nothing', () {
      final data = budget(rules: [monthly('Pool', 30, 8, 'sport')]);
      expect(days(data, essential), isEmpty);
    });
  });

  group('envelope alerts (R10, R11, R15)', () {
    test('Every day: near the limit and overspent', () {
      expect(everyDay.sendsAlert(EnvelopeStatus.nearLimit), isTrue);
      expect(everyDay.sendsAlert(EnvelopeStatus.overspent), isTrue);
      expect(everyDay.sendsAlert(EnvelopeStatus.onTrack), isFalse);
    });

    test('Weekly summary: none', () {
      for (final status in EnvelopeStatus.values) {
        expect(weekly.sendsAlert(status), isFalse);
      }
    });

    test('Only what matters: overspent only', () {
      expect(essential.sendsAlert(EnvelopeStatus.nearLimit), isFalse);
      expect(essential.sendsAlert(EnvelopeStatus.overspent), isTrue);
    });

    test('the envelopes switch off, or notifications off: none', () {
      for (final settings in [
        everyDay.copyWith(envelopes: false),
        const NotificationSettings(),
      ]) {
        expect(settings.sendsAlert(EnvelopeStatus.overspent), isFalse);
      }
    });

    test('the alerts of one posting come together', () {
      // A newspaper, 9.90 € on the 8th in Subscriptions; Envelo opened on
      // 8 December posts it with the phone plan. Without Spotify, whose
      // payment on the 10th would count as upcoming in Subscriptions.
      final data = budget(
        rules: [netflix, phone, gym, monthly('Newspaper', 9.90, 8, 'subs')],
      );
      final today = d('2026-12-08');
      final posted = BudgetEngine.occurrencesToPost(data, today: today);
      expect(
        posted.map((t) => t.recurringRuleId),
        unorderedEquals(['phone plan', 'newspaper']),
      );
      final alerts = NotificationPlanner.alertsAfterPosting(
        data,
        posted,
        today: today,
      );
      // The newspaper sends nothing now: a posting never sends "near the
      // limit" (spec 0019, R14). "Internet & phone is over by 0.99 €" alone.
      expect(alerts.map((a) => (a.envelope.name, a.status, a.available)), [
        ('Internet & phone', EnvelopeStatus.overspent, eur(-0.99)),
      ]);
      // Only what matters keeps it.
      expect(
        alerts
            .where((a) => essential.sendsAlert(a.status))
            .map((a) => a.envelope.name),
        ['Internet & phone'],
      );
    });
  });

  group('the invitation (R1)', () {
    test('a recurring payment that is not ended, in a live envelope', () {
      expect(
        NotificationPlanner.hasPaymentsToAnnounce(
          budget(),
          today: d('2026-12-05'),
        ),
        isTrue,
      );
    });

    test('no recurring payment, ended ones, archived envelopes: no', () {
      final today = d('2026-12-05');
      expect(
        NotificationPlanner.hasPaymentsToAnnounce(
          budget(rules: []),
          today: today,
        ),
        isFalse,
      );
      expect(
        NotificationPlanner.hasPaymentsToAnnounce(
          budget(
            rules: [
              monthly(
                'Old',
                5,
                1,
                'subs',
                start: '2026-01-01',
                end: '2026-11-01',
              ),
            ],
          ),
          today: today,
        ),
        isFalse,
      );
      expect(
        NotificationPlanner.hasPaymentsToAnnounce(
          budget(
            rules: [monthly('Magazine', 5, 9, 'old')],
            extraEnvelopes: [
              Envelope(id: 'old', name: 'Old', archivedOn: d('2026-12-01')),
            ],
          ),
          today: today,
        ),
        isFalse,
      );
      // Ends today: not ended yet.
      expect(
        NotificationPlanner.hasPaymentsToAnnounce(
          budget(
            rules: [
              monthly(
                'Last',
                5,
                5,
                'subs',
                start: '2026-01-01',
                end: '2026-12-05',
              ),
            ],
          ),
          today: today,
        ),
        isTrue,
      );
    });
  });

  test('CalendarDate.weekday: 7 December 2026 is a Monday', () {
    expect(d('2026-12-07').weekday, DateTime.monday);
    expect(d('2026-12-13').weekday, DateTime.sunday);
  });
}
