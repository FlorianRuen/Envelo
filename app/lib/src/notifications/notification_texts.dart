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
/// (spec 0012, "Screens and text"), amounts formatted as everywhere in the
/// app (R12).
class NotificationTexts {
  NotificationTexts(Locale locale)
    : l10n = lookupAppLocalizations(locale),
      _tag = locale.toLanguageTag();

  final AppLocalizations l10n;
  final String _tag;

  /// The names of the three Android channels: those of the switches (R9).
  Map<NotificationKind, String> get channelNames => {
    NotificationKind.upcomingPayments: l10n.notificationsUpcoming,
    NotificationKind.envelopes: l10n.notificationsEnvelopes,
    NotificationKind.subscriptions: l10n.notificationsSubscriptions,
  };

  String _money(Money amount) => formatMoney(amount, _tag);

  NotificationMessage of(PlannedNotification notification) =>
      switch (notification) {
        UpcomingPaymentsNotification() => payments(notification),
        SubscriptionReminder() => reminder(notification),
      };

  /// R5: one payment, or several, with their effect on their envelopes.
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
        kind: NotificationKind.upcomingPayments,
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
      kind: NotificationKind.upcomingPayments,
      title: today
          ? l10n.notifyManyToday(payments.length, total)
          : l10n.notifyManyTomorrow(payments.length, total),
      body: [for (final p in payments) '${p.name} ${_money(p.amount)}']
          .join(' · '),
      lines: [
        for (final p in payments)
          _withEffect(
            l10n.notifyPaymentLine(p.name, _money(p.amount), p.envelope.name),
            p,
          ),
      ],
      payload: Routes.recurring,
    );
  }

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

  /// R8: the reminders of spec 0011, R9.
  NotificationMessage reminder(SubscriptionReminder reminder) {
    final date = DateFormat.MMMMd(_tag).format(
      DateTime(
        reminder.commitmentEnd.year,
        reminder.commitmentEnd.month,
        reminder.commitmentEnd.day,
      ),
    );
    return NotificationMessage(
      id: notificationId(
        'reminder|${reminder.ruleId}|${reminder.commitmentEnd}|'
        '${reminder.daysBefore}',
      ),
      kind: NotificationKind.subscriptions,
      title: reminder.renews
          ? l10n.reminderRenews(reminder.name, date)
          : l10n.reminderCommitmentEnds(reminder.name, date),
      body: l10n.reminderRenewBody,
      payload: Routes.subscriptions,
    );
  }

  /// R6: an envelope near the limit or overspent, sent at once.
  NotificationMessage alert(EnvelopeAlert alert) {
    final name = alert.envelope.name;
    return NotificationMessage(
      id: notificationId(
        'envelope|${alert.period.start}|${alert.envelope.id}|'
        '${alert.status.name}',
      ),
      kind: NotificationKind.envelopes,
      title: alert.status == EnvelopeStatus.overspent
          ? l10n.notifyOverspent(name, _money(alert.overBy))
          : l10n.notifyNearLimit(name, _money(alert.available)),
      payload: Routes.envelope(alert.envelope.id),
    );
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
