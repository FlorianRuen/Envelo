import 'dart:ui';

import 'package:envelo_core/envelo_core.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../formatting/money_format.dart';
import '../routing/router.dart';
import 'local_notifications.dart';

/// The language notifications are written in: the app's (R11), that is
/// [chosen], or else the phone's first language Envelo speaks, or else the
/// first one Envelo has, as the app itself resolves it.
Locale notificationLocale(Locale? chosen, List<Locale> phone) {
  if (chosen != null) return chosen;
  const supported = AppLocalizations.supportedLocales;
  for (final locale in phone) {
    for (final candidate in supported) {
      if (candidate.languageCode == locale.languageCode) return candidate;
    }
  }
  return supported.first;
}

/// Writes the notifications planned by `envelo_core` in the app's language
/// (spec 0012 and spec 0015, "Screens and text"), amounts formatted as
/// everywhere in the app (spec 0012, R12).
class NotificationTexts {
  NotificationTexts(Locale locale)
    : l10n = lookupAppLocalizations(locale),
      _tag = locale.toLanguageTag();

  final AppLocalizations l10n;
  final String _tag;

  /// The names of the four Android channels: those of the switches, and of
  /// the weekly summary (spec 0012, R9; spec 0015, R17).
  Map<NotificationChannel, String> get channelNames => {
    NotificationChannel.upcomingPayments: l10n.notificationsUpcoming,
    NotificationChannel.envelopes: l10n.notificationsEnvelopes,
    NotificationChannel.subscriptions: l10n.notificationsSubscriptions,
    NotificationChannel.weeklySummary: l10n.notificationsPaceWeekly,
  };

  String _money(Money amount) => formatMoney(amount, _tag);

  NotificationMessage of(ScheduledNotification notification) =>
      switch (notification) {
        DayNotification() => day(notification),
        WeeklySummary() => week(notification),
      };

  /// The one notification of a day (spec 0015, R9, R15): its payments, its
  /// reminders, or both.
  NotificationMessage day(DayNotification notification) {
    final id = notificationId('day|${notification.date}');
    final reminders = notification.reminders;
    final payments = notification.payments;
    if (payments == null) {
      if (reminders.length == 1) {
        // Spec 0011's reminder, unchanged.
        return reminder(reminders.single).withId(id);
      }
      final titles = [for (final r in reminders) _reminderTitle(r)];
      return NotificationMessage(
        id: id,
        channel: NotificationChannel.subscriptions,
        title: l10n.notifyRemindersMany(reminders.length),
        body: titles.join(' · '),
        lines: titles,
        payload: Routes.subscriptions,
      );
    }
    final message = notification.onlyOverspent
        ? _over(payments)
        : this.payments(payments);
    if (reminders.isEmpty) return message.withId(id);
    // The payments' title and text, then the reminders.
    return NotificationMessage(
      id: id,
      channel: NotificationChannel.upcomingPayments,
      title: message.title,
      body: '${message.body} · ${l10n.notifyRemindersCount(reminders.length)}',
      lines: [
        if (message.lines.isEmpty) ?message.body else ...message.lines,
        for (final r in reminders) _reminderTitle(r),
      ],
      payload: message.payload,
    );
  }

  /// Spec 0012, R5: one payment, or several, with their effect on their
  /// envelopes.
  NotificationMessage payments(UpcomingPaymentsNotification notification) {
    final today = notification.isOnTheDay;
    final payments = notification.payments;
    final id = notificationId('payments|${notification.dueDate}');
    if (payments.length == 1) {
      final payment = payments.single;
      final amount = _money(payment.amount);
      // Overspent, nothing is left: the ending says by how much.
      final left = payment.availableAfter.isNegative
          ? Money.zero(payment.amount.currency)
          : payment.availableAfter;
      return NotificationMessage(
        id: id,
        channel: NotificationChannel.upcomingPayments,
        title: today
            ? l10n.notifyOneToday(payment.name, amount)
            : l10n.notifyOneTomorrow(payment.name, amount),
        body: _withEffect(
          l10n.notifyFromEnvelope(payment.envelope.name, _money(left)),
          payment,
        ),
        payload: Routes.recurring,
      );
    }
    final total = _money(notification.total);
    return NotificationMessage(
      id: id,
      channel: NotificationChannel.upcomingPayments,
      title: today
          ? l10n.notifyManyToday(payments.length, total)
          : l10n.notifyManyTomorrow(payments.length, total),
      body: _short(payments),
      lines: [for (final p in payments) _line(p)],
      payload: Routes.recurring,
    );
  }

  /// Spec 0015, R15: the payments that leave their envelope overspent.
  NotificationMessage _over(UpcomingPaymentsNotification notification) {
    final today = notification.isOnTheDay;
    final payments = notification.payments;
    final over = notification.envelopesOver;
    final id = notificationId('over|${notification.dueDate}');
    if (over.length == 1) {
      final envelope = over.single;
      final amount = _money(envelope.overBy);
      return NotificationMessage(
        id: id,
        channel: NotificationChannel.upcomingPayments,
        title: today
            ? l10n.notifyOverToday(envelope.envelope.name, amount)
            : l10n.notifyOverTomorrow(envelope.envelope.name, amount),
        body: _short(payments),
        payload: Routes.envelope(envelope.envelope.id),
      );
    }
    return NotificationMessage(
      id: id,
      channel: NotificationChannel.upcomingPayments,
      title: today
          ? l10n.notifyOverManyToday(over.length)
          : l10n.notifyOverManyTomorrow(over.length),
      body: _short(payments),
      lines: [for (final p in payments) _line(p)],
      payload: Routes.envelopes,
    );
  }

  /// Spec 0015, R11 to R14: the Monday summary of the week.
  NotificationMessage week(WeeklySummary summary) {
    final payments = summary.payments;
    final reminders = [for (final r in summary.reminders) _reminderTitle(r)];
    final envelopes = [for (final e in summary.envelopes) _alertTitle(e)];
    return NotificationMessage(
      id: notificationId('week|${summary.date}'),
      channel: NotificationChannel.weeklySummary,
      title: payments.isEmpty
          ? l10n.notifyWeekTitle
          : l10n.notifyWeekPayments(payments.length, _money(summary.total)),
      body: payments.isEmpty
          ? [...reminders, ...envelopes].join(' · ')
          : _short(payments),
      lines: [
        for (final p in payments) l10n.notifyWeekLine(_weekday(p), _line(p)),
        ...reminders,
        ...envelopes,
      ],
      payload: Routes.home,
    );
  }

  /// "Tue 8", "mar. 8": the short weekday and the day of the month.
  String _weekday(UpcomingPayment payment) {
    final date = payment.dueDate;
    final weekday = DateFormat.E(_tag)
        .format(DateTime(date.year, date.month, date.day));
    return '$weekday ${date.day}';
  }

  /// "Phone plan 19.99 € · Gym 29.90 €".
  String _short(List<UpcomingPayment> payments) =>
      [for (final p in payments) '${p.name} ${_money(p.amount)}'].join(' · ');

  /// "Spotify 11.12 € · Subscriptions, Subscriptions at 88 %".
  String _line(UpcomingPayment p) => _withEffect(
    l10n.notifyPaymentLine(p.name, _money(p.amount), p.envelope.name),
    p,
  );

  /// [text], with ", Subscriptions at 88 %" or ", Subscriptions over by
  /// 12.40 €" when [payment] leaves its envelope near the limit or
  /// overspent.
  String _withEffect(String text, UpcomingPayment payment) {
    final envelope = payment.envelope.name;
    final effect = switch (payment.statusAfter) {
      EnvelopeStatus.onTrack => null,
      EnvelopeStatus.nearLimit => l10n.notifyEnvelopeAt(
        envelope,
        payment.usedPercentAfter ?? 100,
      ),
      EnvelopeStatus.overspent => l10n.notifyEnvelopeOverBy(
        envelope,
        _money(payment.overBy!),
      ),
    };
    return effect == null ? text : '$text, $effect';
  }

  /// Spec 0012, R8: the reminders of spec 0011, R9.
  NotificationMessage reminder(SubscriptionReminder reminder) =>
      NotificationMessage(
        id: notificationId(
          'reminder|${reminder.ruleId}|${reminder.commitmentEnd}|'
          '${reminder.daysBefore}',
        ),
        channel: NotificationChannel.subscriptions,
        title: _reminderTitle(reminder),
        body: l10n.reminderRenewBody,
        payload: Routes.subscriptions,
      );

  String _reminderTitle(SubscriptionReminder reminder) {
    final date = DateFormat.MMMMd(_tag).format(
      DateTime(
        reminder.commitmentEnd.year,
        reminder.commitmentEnd.month,
        reminder.commitmentEnd.day,
      ),
    );
    return reminder.renews
        ? l10n.reminderRenews(reminder.name, date)
        : l10n.reminderCommitmentEnds(reminder.name, date);
  }

  /// Spec 0012, R6; spec 0015, R10: the envelope alerts of one posting, as
  /// one notification.
  NotificationMessage alerts(List<EnvelopeAlert> alerts) {
    if (alerts.length == 1) return alert(alerts.single);
    final titles = [for (final a in alerts) _alertTitle(a)];
    return NotificationMessage(
      id: notificationId(
        'envelopes|${alerts.first.period.start}|'
        '${[for (final a in alerts) '${a.envelope.id}:${a.status.name}'].join(',')}',
      ),
      channel: NotificationChannel.envelopes,
      title: l10n.notifyEnvelopesMany(alerts.length),
      body: titles.join(' · '),
      lines: titles,
      payload: Routes.envelopes,
    );
  }

  /// Spec 0012, R6: an envelope near the limit or overspent, sent at once.
  NotificationMessage alert(EnvelopeAlert alert) => NotificationMessage(
    id: notificationId(
      'envelope|${alert.period.start}|${alert.envelope.id}|'
      '${alert.status.name}',
    ),
    channel: NotificationChannel.envelopes,
    title: _alertTitle(alert),
    payload: Routes.envelope(alert.envelope.id),
  );

  /// "Groceries is near the limit: 41.60 € left", "Outings is over by
  /// 22.50 €".
  String _alertTitle(EnvelopeAlert alert) {
    final name = alert.envelope.name;
    return alert.status == EnvelopeStatus.overspent
        ? l10n.notifyOverspent(name, _money(alert.overBy))
        : l10n.notifyNearLimit(name, _money(alert.available));
  }
}

/// A notification id that stays the same from one run to the next for the
/// same [key] (FNV-1a, 31 bits): scheduling again replaces rather than
/// adds.
int notificationId(String key) {
  var hash = 0x811c9dc5;
  for (final unit in key.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}
