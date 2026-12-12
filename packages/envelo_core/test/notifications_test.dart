// Notifications planned from the budget (spec 0012, R5, R6, R8; spec 0011,
// R9), with the spec's examples.
import 'package:envelo_core/envelo_core.dart';
import 'package:test/test.dart';

CalendarDate d(String iso) => CalendarDate.parse(iso);
Money eur(num amount) => Money((amount * 100).round(), Currency.eur);

RecurringRule monthly(
  String name,
  num price,
  int day,
  String envelope, {
  String start = '2026-11-01',
  String? end,
  bool subscription = false,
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
  kind: subscription ? RecurringKind.subscription : RecurringKind.directDebit,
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

/// Subscriptions: 45.00 € allocated, 15.00 € spent in December; Netflix
/// (13.49 €) and Spotify (11.12 €) on the 5th (spec 0012, "The day
/// before").
BudgetData subscriptions({
  List<RecurringRule> extraRules = const [],
  List<Envelope> extraEnvelopes = const [],
  List<Transaction> extraTransactions = const [],
  Set<String> dismissed = const {},
}) => BudgetData(
  currency: Currency.eur,
  periodRule: PeriodRule.firstOfMonth,
  envelopes: [
    const Envelope(id: 'subs', name: 'Subscriptions'),
    const Envelope(id: 'misc', name: 'Misc', isDefault: true),
    ...extraEnvelopes,
  ],
  allocations: [
    Allocation(envelopeId: 'subs', from: d('2026-01-01'), amount: eur(45)),
  ],
  transactions: [
    spend('music-box', '2026-12-01', 15, 'subs'),
    ...extraTransactions,
  ],
  recurringRules: [
    monthly('Netflix', 13.49, 5, 'subs', start: '2026-12-01'),
    monthly('Spotify', 11.12, 5, 'subs', start: '2026-12-01'),
    ...extraRules,
  ],
  dismissedOccurrenceIds: dismissed,
);

const on = NotificationSettings(enabled: true);

List<UpcomingPaymentsNotification> payments(
  BudgetData data,
  NotificationSettings settings,
  String today,
) => NotificationPlanner.plan(
  data,
  settings,
  today: d(today),
).whereType<UpcomingPaymentsNotification>().toList();

List<SubscriptionReminder> reminders(
  BudgetData data,
  String today, {
  NotificationSettings settings = on,
}) => NotificationPlanner.plan(
  data,
  settings,
  today: d(today),
).whereType<SubscriptionReminder>().toList();

void main() {
  group('settings', () {
    test('off at first; when on, every kind, the day before at 9:00', () {
      const settings = NotificationSettings();
      expect(settings.enabled, isFalse);
      expect(settings.upcomingPayments, isTrue);
      expect(settings.envelopes, isTrue);
      expect(settings.subscriptions, isTrue);
      expect(settings.noticeDay, PaymentNoticeDay.dayBefore);
      expect((settings.hour, settings.minute), (9, 0));
      for (final kind in NotificationKind.values) {
        expect(settings.sends(kind), isFalse);
        expect(on.sends(kind), isTrue);
      }
    });

    test('nothing is planned while notifications are off', () {
      expect(
        NotificationPlanner.plan(
          subscriptions(),
          const NotificationSettings(),
          today: d('2026-12-02'),
        ),
        isEmpty,
      );
    });

    test('a kind switched off is not planned', () {
      final data = subscriptions(
        extraRules: [
          monthly(
            'Phone plan',
            19.99,
            12,
            'subs',
            subscription: true,
            commitment: '2026-12-20',
          ),
        ],
      );
      final noPayments = NotificationPlanner.plan(
        data,
        on.copyWith(upcomingPayments: false),
        today: d('2026-12-02'),
      );
      expect(noPayments, isNotEmpty);
      expect(noPayments.whereType<UpcomingPaymentsNotification>(), isEmpty);
      final noReminders = NotificationPlanner.plan(
        data,
        on.copyWith(subscriptions: false),
        today: d('2026-12-02'),
      );
      expect(noReminders, isNotEmpty);
      expect(noReminders.whereType<SubscriptionReminder>(), isEmpty);
    });
  });

  group('upcoming payments (R5)', () {
    test('the day before: one notification on 4 December at 9:00', () {
      final planned = NotificationPlanner.plan(
        subscriptions(),
        on,
        today: d('2026-12-02'),
      );
      expect(planned, hasLength(1));
      final notification = planned.single as UpcomingPaymentsNotification;
      expect(notification.kind, NotificationKind.upcomingPayments);
      expect(notification.date, d('2026-12-04'));
      expect((notification.hour, notification.minute), (9, 0));
      expect(notification.dueDate, d('2026-12-05'));
      expect(notification.isOnTheDay, isFalse);
      // "2 payments tomorrow: 24.61 €"
      expect(notification.total, eur(24.61));
      expect(notification.payments, hasLength(2));

      // "Netflix 13.49 € · Subscriptions": no ending.
      final netflix = notification.payments[0];
      expect(netflix.name, 'Netflix');
      expect(netflix.amount, eur(13.49));
      expect(netflix.envelope.name, 'Subscriptions');
      expect(netflix.availableAfter, eur(16.51));
      expect(netflix.overBy, isNull);

      // "Spotify 11.12 € · Subscriptions": 39.61 € of 45.00 €, but a planned
      // payment never makes its envelope near the limit (spec 0019, R13):
      // no "Subscriptions at 88 %" ending any more.
      final spotify = notification.payments[1];
      expect(spotify.name, 'Spotify');
      expect(spotify.amount, eur(11.12));
      expect(spotify.availableAfter, eur(5.39));
      expect(spotify.overBy, isNull);
    });

    test('planned on the day before itself, it is still sent that day', () {
      final planned = payments(subscriptions(), on, '2026-12-04');
      expect(planned.single.date, d('2026-12-04'));
    });

    test('on the day moves it to 5 December; another time moves the hour', () {
      final planned = payments(
        subscriptions(),
        on.copyWith(noticeDay: PaymentNoticeDay.onTheDay, hour: 18, minute: 30),
        '2026-12-02',
      );
      expect(planned, hasLength(1));
      expect(planned.single.date, d('2026-12-05'));
      expect(planned.single.isOnTheDay, isTrue);
      expect((planned.single.hour, planned.single.minute), (18, 30));
      expect(planned.single.payments.last.availableAfter, eur(5.39));
    });

    test('on the day, payments already posted today are still announced', () {
      final base = subscriptions();
      final posted = BudgetEngine.occurrencesToPost(
        base,
        today: d('2026-12-05'),
      );
      final data = subscriptions(extraTransactions: posted);
      final planned = payments(
        data,
        on.copyWith(noticeDay: PaymentNoticeDay.onTheDay),
        '2026-12-05',
      );
      expect(planned.first.date, d('2026-12-05'));
      expect(planned.first.total, eur(24.61));
      expect(planned.first.payments.last.availableAfter, eur(5.39));
      expect(planned.first.payments.last.overBy, isNull);
    });

    test('the largest payment first, and the overspent amount', () {
      final data = subscriptions(
        extraEnvelopes: const [Envelope(id: 'home', name: 'Rent')],
        extraRules: [monthly('Rent', 850, 5, 'home')],
      );
      final payment = payments(data, on, '2026-12-02').single;
      expect(payment.payments.map((p) => p.name), [
        'Rent',
        'Netflix',
        'Spotify',
      ]);
      expect(payment.total, eur(874.61));
      // Rent has no allocation: over by all of it.
      final rent = payment.payments.first;
      expect(rent.availableAfter, eur(-850));
      expect(rent.overBy, eur(850));
    });

    test('payments due earlier in the period count before', () {
      final data = subscriptions(
        extraRules: [monthly('Cloud', 20, 3, 'subs', start: '2026-12-01')],
      );
      final planned = payments(data, on, '2026-12-01');
      expect(planned.map((n) => n.dueDate), [d('2026-12-03'), d('2026-12-05')]);
      // 15.00 + 20.00 + 13.49 + 11.12 = 59.61 € of 45.00 €.
      final spotify = planned[1].payments.last;
      expect(spotify.availableAfter, eur(-14.61));
      expect(spotify.overBy, eur(14.61));
    });

    test('ended payments are left out', () {
      final data = subscriptions(
        extraRules: [
          monthly(
            'Gym',
            30,
            10,
            'subs',
            start: '2026-01-01',
            end: '2026-11-10',
          ),
        ],
      );
      expect(
        payments(
          data,
          on,
          '2026-12-02',
        ).expand((n) => n.payments).map((p) => p.name),
        isNot(contains('Gym')),
      );
    });

    test('payments of archived envelopes are left out', () {
      final data = subscriptions(
        extraEnvelopes: [
          Envelope(id: 'old', name: 'Old', archivedOn: d('2026-12-01')),
        ],
        extraRules: [monthly('Magazine', 5, 10, 'old')],
      );
      final names = payments(
        data,
        on,
        '2026-12-02',
      ).expand((n) => n.payments).map((p) => p.name);
      expect(names, isNot(contains('Magazine')));
    });

    test('a deleted posted payment is left out', () {
      final netflixId = EnveloIds.occurrenceId('netflix', d('2026-12-05'));
      final planned = payments(
        subscriptions(dismissed: {netflixId}),
        on,
        '2026-12-02',
      );
      expect(planned.single.payments.map((p) => p.name), ['Spotify']);
    });

    test('the horizon is 30 days, today included', () {
      // Due on the 1st of every month from 2027.
      final data = subscriptions(
        extraRules: [monthly('Rent', 850, 1, 'subs', start: '2027-01-01')],
      );
      // The day before: sent on 31 December, 29 days after 2 December.
      expect(
        payments(data, on, '2026-12-02').map((n) => n.date),
        containsAll([d('2026-12-04'), d('2026-12-31')]),
      );
      // From 3 December, 31 December is still in; 1 January is not.
      final fromThird = payments(data, on, '2026-12-03');
      expect(fromThird.map((n) => n.date), [d('2026-12-04'), d('2026-12-31')]);
      // On the day: 1 January is 30 days after 2 December, out.
      final onTheDay = on.copyWith(noticeDay: PaymentNoticeDay.onTheDay);
      expect(payments(data, onTheDay, '2026-12-02').map((n) => n.date), [
        d('2026-12-05'),
      ]);
      expect(payments(data, onTheDay, '2026-12-03').map((n) => n.date), [
        d('2026-12-05'),
        d('2027-01-01'),
      ]);
    });
  });

  group('subscription reminders (R8, spec 0011 R9)', () {
    final phone = monthly(
      'Phone plan',
      19.99,
      12,
      'subs',
      subscription: true,
      commitment: '2027-06-12',
    );

    test('13 May and 5 June 2027 for a commitment until 12 June 2027', () {
      final data = subscriptions(extraRules: [phone]);
      final first = reminders(data, '2027-05-01');
      expect(first, hasLength(1));
      expect(first.single.kind, NotificationKind.subscriptions);
      expect(first.single.date, d('2027-05-13'));
      expect((first.single.hour, first.single.minute), (9, 0));
      expect(first.single.daysBefore, 30);
      expect(first.single.name, 'Phone plan');
      expect(first.single.commitmentEnd, d('2027-06-12'));
      expect(first.single.renews, isFalse);

      final both = reminders(data, '2027-05-13');
      expect(both.map((r) => (r.date, r.daysBefore)), [
        (d('2027-05-13'), 30),
        (d('2027-06-05'), 7),
      ]);
      expect(reminders(data, '2027-05-14').map((r) => r.date), [
        d('2027-06-05'),
      ]);
      expect(reminders(data, '2027-06-06'), isEmpty);
      // Before the horizon reaches 13 May.
      expect(reminders(data, '2027-04-13'), isEmpty);
    });

    test('at the chosen time', () {
      final data = subscriptions(extraRules: [phone]);
      final reminder = reminders(
        data,
        '2027-05-13',
        settings: on.copyWith(hour: 7, minute: 45),
      ).first;
      expect((reminder.hour, reminder.minute), (7, 45));
    });

    test('a renewal reminds before each renewal in the range', () {
      final data = subscriptions(
        extraRules: [
          monthly(
            'Box',
            30,
            20,
            'subs',
            subscription: true,
            commitment: '2026-12-20',
            renewal: 1,
          ),
        ],
      );
      final planned = reminders(data, '2026-12-12');
      expect(planned.map((r) => (r.date, r.commitmentEnd, r.daysBefore)), [
        (d('2026-12-13'), d('2026-12-20'), 7),
        (d('2026-12-21'), d('2027-01-20'), 30),
      ]);
      expect(planned.every((r) => r.renews), isTrue);
    });

    test('no commitment, a past one, or payments stopped: no reminder', () {
      final data = subscriptions(
        extraRules: [
          monthly('Free', 5, 12, 'subs', subscription: true),
          monthly(
            'Past',
            5,
            12,
            'subs',
            subscription: true,
            commitment: '2026-11-01',
          ),
          monthly(
            'Stopped',
            5,
            12,
            'subs',
            subscription: true,
            commitment: '2027-01-01',
            end: '2026-12-12',
          ),
          // Not a subscription: commitment ignored.
          monthly('Plain', 5, 12, 'subs', commitment: '2027-01-01'),
        ],
      );
      expect(reminders(data, '2026-12-12'), isEmpty);
    });

    test('a subscription of an archived envelope is left out', () {
      final data = subscriptions(
        extraEnvelopes: [
          Envelope(id: 'old', name: 'Old', archivedOn: d('2026-12-01')),
        ],
        extraRules: [
          monthly(
            'Phone plan',
            19.99,
            12,
            'old',
            subscription: true,
            commitment: '2027-01-01',
          ),
        ],
      );
      expect(reminders(data, '2026-12-12'), isEmpty);
    });
  });

  test('notifications are in the order they are sent', () {
    final data = subscriptions(
      extraRules: [
        monthly(
          'Phone plan',
          19.99,
          12,
          'subs',
          subscription: true,
          commitment: '2027-01-03',
        ),
      ],
    );
    final planned = NotificationPlanner.plan(data, on, today: d('2026-12-02'));
    expect(planned.map((n) => (n.date, n.kind)), [
      (d('2026-12-04'), NotificationKind.upcomingPayments),
      (d('2026-12-04'), NotificationKind.subscriptions),
      (d('2026-12-11'), NotificationKind.upcomingPayments),
      (d('2026-12-27'), NotificationKind.subscriptions),
    ]);
  });

  group('envelope alerts (R6; spec 0019, R14)', () {
    /// Alex's budget on 1 December (spec 0012, "At start").
    BudgetData alex({num groceriesSpent = 0}) => BudgetData(
      currency: Currency.eur,
      periodRule: PeriodRule.firstOfMonth,
      envelopes: [
        const Envelope(id: 'rent', name: 'Rent'),
        const Envelope(id: 'phone', name: 'Internet & phone'),
        const Envelope(id: 'food', name: 'Groceries'),
        Envelope(id: 'old', name: 'Old', archivedOn: d('2026-12-01')),
      ],
      allocations: [
        Allocation(envelopeId: 'rent', from: d('2026-01-01'), amount: eur(850)),
        Allocation(envelopeId: 'phone', from: d('2026-01-01'), amount: eur(25)),
        Allocation(envelopeId: 'food', from: d('2026-01-01'), amount: eur(200)),
        Allocation(envelopeId: 'old', from: d('2026-01-01'), amount: eur(10)),
      ],
      transactions: [
        spend('router', '2026-12-01', 6, 'phone'),
        if (groceriesSpent > 0)
          spend('market', '2026-12-01', groceriesSpent, 'food'),
        // November's payments, already posted.
        for (final rule in ['rent', 'phone plan', 'basket', 'archive'])
          Transaction(
            id: EnveloIds.occurrenceId(rule, d('2026-11-01')),
            date: d('2026-11-01'),
            amount: eur(1),
            envelopeId: 'misc',
            recurringRuleId: rule,
          ),
      ],
      recurringRules: [
        monthly('Rent', 850, 1, 'rent'),
        monthly('Phone plan', 19.99, 1, 'phone'),
        monthly('Basket', 15, 1, 'food'),
        monthly('Archive', 20, 1, 'old'),
      ],
    );

    test('at start: Internet & phone over by 0.99 €, Rent in full not', () {
      final data = alex();
      final today = d('2026-12-01');
      final posted = BudgetEngine.occurrencesToPost(data, today: today);
      expect(posted, hasLength(4));
      final alerts = NotificationPlanner.alertsAfterPosting(
        data,
        posted,
        today: today,
      );
      expect(alerts, hasLength(1));
      final alert = alerts.single;
      expect(alert.envelope.name, 'Internet & phone');
      expect(alert.status, EnvelopeStatus.overspent);
      expect(alert.overBy, eur(0.99));
      expect(alert.period, BudgetPeriod(d('2026-12-01'), d('2026-12-31')));
    });

    test('a posting never sends near the limit (spec 0019, R14)', () {
      final data = alex(groceriesSpent: 150);
      final today = d('2026-12-01');
      final posted = BudgetEngine.occurrencesToPost(data, today: today);
      final alerts = NotificationPlanner.alertsAfterPosting(
        data,
        posted,
        today: today,
      );
      // Groceries, 150.00 € by hand of the 185.00 € free once the basket
      // (15.00 €) is set aside: 81 %, near the limit on Home, but the
      // posting does not say so. Internet & phone, over, does.
      expect(alerts.map((a) => (a.envelope.name, a.status)), [
        ('Internet & phone', EnvelopeStatus.overspent),
      ]);
      final after = BudgetEngine.summarize(
        BudgetData(
          currency: data.currency,
          periodRule: data.periodRule,
          envelopes: data.envelopes,
          allocations: data.allocations,
          transactions: [...data.transactions, ...posted],
          recurringRules: data.recurringRules,
        ),
        BudgetPeriod(d('2026-12-01'), d('2026-12-31')),
        today: today,
      );
      final groceries = after.envelopes.singleWhere(
        (e) => e.envelope.id == 'food',
      );
      expect(groceries.status, EnvelopeStatus.nearLimit);
      expect(groceries.available, eur(35));
    });

    test('a change of spending by hand still alerts near the limit', () {
      // A change from another device (sync, phase 2): 150.00 € more spent
      // by hand on Groceries, with the basket already taken (ADR 0014).
      final period = BudgetPeriod(d('2026-12-01'), d('2026-12-31'));
      final today = d('2026-12-01');
      final base = alex();
      final posted = BudgetEngine.occurrencesToPost(base, today: today);
      BudgetData withSpending(num groceries) => BudgetData(
        currency: base.currency,
        periodRule: base.periodRule,
        envelopes: base.envelopes,
        allocations: base.allocations,
        transactions: [
          ...alex(groceriesSpent: groceries).transactions,
          ...posted,
        ],
        recurringRules: base.recurringRules,
      );
      final alerts = NotificationPlanner.envelopeAlerts(
        BudgetEngine.summarize(withSpending(0), period, today: today),
        BudgetEngine.summarize(withSpending(150), period, today: today),
      );
      expect(alerts.single.envelope.name, 'Groceries');
      expect(alerts.single.status, EnvelopeStatus.nearLimit);
      expect(alerts.single.available, eur(35));
    });

    test('nothing posted in the period, nothing sent', () {
      final data = alex();
      final alerts = NotificationPlanner.alertsAfterPosting(data, [
        spend('old', '2026-11-20', 500, 'phone'),
      ], today: d('2026-12-01'));
      expect(alerts, isEmpty);
    });

    test('an envelope already in that state is not sent again', () {
      final data = alex();
      final period = BudgetPeriod(d('2026-12-01'), d('2026-12-31'));
      final summary = BudgetEngine.summarize(
        data,
        period,
        today: d('2026-12-01'),
      );
      expect(NotificationPlanner.envelopeAlerts(summary, summary), isEmpty);
    });
  });
}
