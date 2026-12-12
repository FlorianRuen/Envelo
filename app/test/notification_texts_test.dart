// Spec 0015: the texts of the notifications at each pace, with the budget
// of the spec's examples, in English and French.
import 'package:envelo/src/notifications/local_notifications.dart';
import 'package:envelo/src/notifications/notification_texts.dart';
import 'package:envelo/src/routing/router.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// [text] with the no-break spaces of French amounts as plain spaces.
String plain(String? text) =>
    (text ?? '').replaceAll(RegExp('[\u00A0\u202F]'), ' ');

RecurringRule monthly(
  String name,
  num price,
  int day,
  String envelope, {
  String? commitment,
  int? renewal,
}) => RecurringRule(
  id: name.toLowerCase(),
  name: name,
  envelopeId: envelope,
  frequency: RecurrenceFrequency.monthly,
  dayOfMonth: day,
  startDate: d('2026-12-01'),
  prices: [Effective(d('2026-12-01'), eur(price))],
  isSubscription: commitment != null,
  commitmentEnd: commitment == null ? null : d(commitment),
  renewalMonths: renewal,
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

/// The budget of spec 0015's examples on Saturday 5 December 2026.
BudgetData budget({List<RecurringRule>? rules}) => BudgetData(
  currency: Currency.eur,
  periodRule: PeriodRule.firstOfMonth,
  envelopes: const [
    Envelope(id: 'subs', name: 'Subscriptions', sortOrder: 1),
    Envelope(id: 'phone', name: 'Internet & phone', sortOrder: 2),
    Envelope(id: 'sport', name: 'Sport', sortOrder: 3),
    Envelope(id: 'food', name: 'Groceries', sortOrder: 4),
  ],
  allocations: [
    Allocation(envelopeId: 'subs', from: d('2026-01-01'), amount: eur(45)),
    Allocation(envelopeId: 'phone', from: d('2026-01-01'), amount: eur(25)),
    Allocation(envelopeId: 'sport', from: d('2026-01-01'), amount: eur(30)),
    Allocation(envelopeId: 'food', from: d('2026-01-01'), amount: eur(320)),
  ],
  transactions: [
    Transaction(
      id: 'music',
      date: d('2026-12-01'),
      amount: eur(15),
      envelopeId: 'subs',
    ),
    Transaction(
      id: EnveloIds.occurrenceId('netflix', d('2026-12-05')),
      date: d('2026-12-05'),
      amount: eur(13.49),
      envelopeId: 'subs',
      recurringRuleId: 'netflix',
    ),
    Transaction(
      id: 'router',
      date: d('2026-12-02'),
      amount: eur(6),
      envelopeId: 'phone',
    ),
    Transaction(
      id: 'market',
      date: d('2026-12-03'),
      amount: eur(278.40),
      envelopeId: 'food',
    ),
  ],
  recurringRules: rules ?? [netflix, spotify, phone, gym],
);

const everyDay = NotificationSettings(enabled: true);

/// What is scheduled for [date], as the phone would show it.
NotificationMessage message(
  NotificationTexts texts,
  String date, {
  BudgetData? data,
  NotificationSettings settings = everyDay,
}) {
  final planned = NotificationPlanner.toSchedule(
    data ?? budget(),
    settings,
    today: d('2026-12-05'),
  );
  return texts.of(planned.singleWhere((n) => n.date == d(date)));
}

void main() {
  late NotificationTexts en;
  late NotificationTexts fr;

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('fr');
    en = NotificationTexts(const Locale('en'));
    fr = NotificationTexts(const Locale('fr'));
  });

  group('Every day (R9)', () {
    test('7 December: the phone plan alone, as spec 0012', () {
      final m = message(en, '2026-12-07');
      expect(m.channel, NotificationChannel.upcomingPayments);
      expect(m.title, 'Phone plan tomorrow: €19.99');
      expect(
        m.body,
        'From Internet & phone · €0.00 left after it, Internet & phone over '
        'by €0.99',
      );
      expect(m.lines, isEmpty);
      expect(m.payload, Routes.recurring);
    });

    test('9 December: two payments with their effects', () {
      final m = message(en, '2026-12-09');
      expect(m.title, '2 payments tomorrow: €41.02');
      expect(m.body, 'Gym €29.90 · Spotify €11.12');
      expect(m.lines, [
        'Gym €29.90 · Sport, Sport at 99 %',
        'Spotify €11.12 · Subscriptions, Subscriptions at 88 %',
      ]);
    });

    test('11 December: the reminder alone, as spec 0011', () {
      final m = message(en, '2026-12-11');
      expect(m.channel, NotificationChannel.subscriptions);
      expect(m.title, 'Spotify renews on January 10');
      expect(m.payload, Routes.subscriptions);
    });

    test('on the day, payments and a reminder in one', () {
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
      final m = message(
        en,
        '2026-12-10',
        data: data,
        settings: everyDay.copyWith(noticeDay: PaymentNoticeDay.onTheDay),
      );
      expect(m.channel, NotificationChannel.upcomingPayments);
      expect(m.title, '2 payments today: €41.02');
      expect(m.body, 'Gym €29.90 · Spotify €11.12 · 1 subscription reminder');
      expect(m.lines, [
        'Gym €29.90 · Sport, Sport at 99 %',
        'Spotify €11.12 · Subscriptions, Subscriptions at 88 %',
        'Spotify renews on January 9',
      ]);
      expect(m.payload, Routes.recurring);
    });

    test('one payment and a reminder: the payment text, then the reminder', () {
      final data = budget(
        rules: [
          monthly('Phone plan', 19.99, 8, 'phone', commitment: '2027-01-07'),
        ],
      );
      // The reminder 30 days before 7 January is on 8 December.
      final m = message(
        fr,
        '2026-12-08',
        data: data,
        settings: everyDay.copyWith(noticeDay: PaymentNoticeDay.onTheDay),
      );
      expect(plain(m.title), 'Phone plan aujourd’hui : 19,99 €');
      expect(
        plain(m.body),
        'Depuis Internet & phone · 0,00 € restants après, Internet & phone '
        'dépassée de 0,99 € · 1 rappel d’abonnement',
      );
      expect(plain(m.lines.last), 'Phone plan : fin d’engagement le 7 janvier');
    });

    test('several reminders and no payment', () {
      final data = budget(
        rules: [
          spotify,
          monthly('Box', 9, 20, 'subs', commitment: '2027-01-10'),
        ],
      );
      final m = message(en, '2026-12-11', data: data);
      expect(m.channel, NotificationChannel.subscriptions);
      expect(m.title, '2 subscriptions end or renew soon');
      expect(m.lines, [
        'Box: commitment ends on January 10',
        'Spotify renews on January 10',
      ]);
      expect(m.payload, Routes.subscriptions);
    });
  });

  group('Weekly summary (R12, R14)', () {
    final weekly = everyDay.copyWith(pace: NotificationPace.weeklySummary);

    test('Monday 7 December', () {
      final m = message(en, '2026-12-07', settings: weekly);
      expect(m.channel, NotificationChannel.weeklySummary);
      expect(m.title, 'This week: 3 payments, €61.01');
      expect(m.body, 'Phone plan €19.99 · Gym €29.90 · Spotify €11.12');
      expect(m.lines, [
        'Tue 8 · Phone plan €19.99 · Internet & phone, Internet & phone over '
            'by €0.99',
        'Thu 10 · Gym €29.90 · Sport, Sport at 99 %',
        'Thu 10 · Spotify €11.12 · Subscriptions, Subscriptions at 88 %',
        'Spotify renews on January 10',
        'Groceries is near the limit: €41.60 left',
      ]);
      expect(m.payload, Routes.home);
    });

    test('Monday 28 December: no payment', () {
      final m = message(en, '2026-12-28', settings: weekly);
      expect(m.title, 'This week in Envelo');
      expect(m.body, 'Spotify renews on January 10');
    });

    test('in French', () {
      final m = message(fr, '2026-12-07', settings: weekly);
      expect(plain(m.title), 'Cette semaine : 3 prélèvements, 61,01 €');
      expect(
        plain(m.lines.first),
        'mar. 8 · Phone plan 19,99 € · Internet & phone, Internet & phone '
        'dépassée de 0,99 €',
      );
    });
  });

  group('Only what matters (R15, R16)', () {
    final essential = everyDay.copyWith(pace: NotificationPace.onlyWhatMatters);

    test('7 December: one envelope goes over', () {
      final m = message(en, '2026-12-07', settings: essential);
      expect(m.channel, NotificationChannel.upcomingPayments);
      expect(m.title, 'Tomorrow, Internet & phone goes over by €0.99');
      expect(m.body, 'Phone plan €19.99');
      expect(m.payload, Routes.envelope('phone'));
    });

    test('several envelopes the same day', () {
      final data = budget(rules: [phone, monthly('Pool', 35, 8, 'sport')]);
      final m = message(en, '2026-12-07', data: data, settings: essential);
      expect(m.title, 'Tomorrow, 2 envelopes go over');
      expect(m.lines, [
        'Pool €35.00 · Sport, Sport over by €5.00',
        'Phone plan €19.99 · Internet & phone, Internet & phone over by €0.99',
      ]);
      expect(m.payload, Routes.envelopes);
    });

    test('on the day', () {
      final m = message(
        en,
        '2026-12-08',
        settings: essential.copyWith(noticeDay: PaymentNoticeDay.onTheDay),
      );
      expect(m.title, 'Today, Internet & phone goes over by €0.99');
    });
  });

  group('envelope alerts (R10)', () {
    final period = BudgetPeriod(d('2026-12-01'), d('2026-12-31'));
    final phoneOver = EnvelopeAlert(
      envelope: const Envelope(id: 'phone', name: 'Internet & phone'),
      status: EnvelopeStatus.overspent,
      available: eur(-0.99),
      period: period,
    );
    final subsNear = EnvelopeAlert(
      envelope: const Envelope(id: 'subs', name: 'Subscriptions'),
      status: EnvelopeStatus.nearLimit,
      available: eur(6.61),
      period: period,
    );

    test('one envelope: spec 0012, opening it', () {
      final m = en.alerts([phoneOver]);
      expect(m.title, 'Internet & phone is over by €0.99');
      expect(m.payload, Routes.envelope('phone'));
    });

    test('several: one notification, opening the Envelopes screen', () {
      final m = en.alerts([phoneOver, subsNear]);
      expect(m.channel, NotificationChannel.envelopes);
      expect(m.title, '2 envelopes need a look');
      expect(m.lines, [
        'Internet & phone is over by €0.99',
        'Subscriptions is near the limit: €6.61 left',
      ]);
      expect(m.payload, Routes.envelopes);
    });
  });

  test('R17: the weekly summary has its own channel', () {
    expect(
      en.channelNames[NotificationChannel.weeklySummary],
      'Weekly summary',
    );
    expect(
      fr.channelNames[NotificationChannel.weeklySummary],
      'Résumé de la semaine',
    );
  });
}
