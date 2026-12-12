import 'budget_engine.dart';
import 'calendar_date.dart';
import 'entities.dart';
import 'money.dart';
import 'period.dart';
import 'recurring.dart';

/// When upcoming payments are announced (spec 0012, R1).
enum PaymentNoticeDay {
  /// The day before the payment is taken. The default.
  dayBefore,

  /// The day it is taken.
  onTheDay,
}

/// The three kinds of notification, one switch and one Android channel each
/// (spec 0012, R1, R9).
enum NotificationKind {
  /// Recurring payments taken tomorrow, or today (R5).
  upcomingPayments,

  /// An envelope near the limit or overspent after a change the person did
  /// not make (R6).
  envelopes,

  /// A subscription's commitment ends or renews soon (R8; spec 0011, R9).
  subscriptions,
}

/// The notification settings of this device (spec 0012, R1). They are not
/// part of the budget: not synced, not in the backup (R3).
final class NotificationSettings {
  const NotificationSettings({
    this.enabled = false,
    this.upcomingPayments = true,
    this.envelopes = true,
    this.subscriptions = true,
    this.noticeDay = PaymentNoticeDay.dayBefore,
    this.hour = 9,
    this.minute = 0,
  }) : assert(hour >= 0 && hour < 24),
       assert(minute >= 0 && minute < 60);

  /// The main switch, off at first.
  final bool enabled;
  final bool upcomingPayments;
  final bool envelopes;
  final bool subscriptions;

  /// When upcoming payments are announced.
  final PaymentNoticeDay noticeDay;

  /// The time every scheduled notification is sent at, local time.
  final int hour;
  final int minute;

  /// Whether notifications of [kind] are sent: the main switch and the
  /// kind's own switch are both on.
  bool sends(NotificationKind kind) =>
      enabled &&
      switch (kind) {
        NotificationKind.upcomingPayments => upcomingPayments,
        NotificationKind.envelopes => envelopes,
        NotificationKind.subscriptions => subscriptions,
      };

  NotificationSettings copyWith({
    bool? enabled,
    bool? upcomingPayments,
    bool? envelopes,
    bool? subscriptions,
    PaymentNoticeDay? noticeDay,
    int? hour,
    int? minute,
  }) => NotificationSettings(
    enabled: enabled ?? this.enabled,
    upcomingPayments: upcomingPayments ?? this.upcomingPayments,
    envelopes: envelopes ?? this.envelopes,
    subscriptions: subscriptions ?? this.subscriptions,
    noticeDay: noticeDay ?? this.noticeDay,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
  );

  @override
  bool operator ==(Object other) =>
      other is NotificationSettings &&
      other.enabled == enabled &&
      other.upcomingPayments == upcomingPayments &&
      other.envelopes == envelopes &&
      other.subscriptions == subscriptions &&
      other.noticeDay == noticeDay &&
      other.hour == hour &&
      other.minute == minute;

  @override
  int get hashCode => Object.hash(
    enabled,
    upcomingPayments,
    envelopes,
    subscriptions,
    noticeDay,
    hour,
    minute,
  );
}

/// A notification to schedule: what it is about and when it is sent, as
/// plain data. The app writes its text, in the app's language.
sealed class PlannedNotification {
  const PlannedNotification({
    required this.date,
    required this.hour,
    required this.minute,
  });

  NotificationKind get kind;

  /// The local day it is sent on.
  final CalendarDate date;

  /// The local time it is sent at.
  final int hour;
  final int minute;
}

/// The recurring payments due on one day (spec 0012, R5).
final class UpcomingPaymentsNotification extends PlannedNotification {
  const UpcomingPaymentsNotification({
    required super.date,
    required super.hour,
    required super.minute,
    required this.dueDate,
    required this.payments,
    required this.total,
  });

  @override
  NotificationKind get kind => NotificationKind.upcomingPayments;

  /// The day the payments are taken: [date], or the day after it.
  final CalendarDate dueDate;

  /// Sent on the day the payments are taken ("today") rather than the day
  /// before ("tomorrow").
  bool get isOnTheDay => dueDate == date;

  /// The payments, largest first, then by name: the order of the text and
  /// of the effects on the envelopes.
  final List<UpcomingPayment> payments;

  /// What they add up to.
  final Money total;
}

/// One payment of an [UpcomingPaymentsNotification], with its effect on its
/// envelope.
final class UpcomingPayment {
  const UpcomingPayment({
    required this.ruleId,
    required this.name,
    required this.amount,
    required this.envelope,
    required this.availableAfter,
    required this.statusAfter,
    required this.usedPercentAfter,
  });

  final String ruleId;
  final String name;
  final Money amount;
  final Envelope envelope;

  /// What is available in the envelope once this payment, and those before
  /// it in its period, are taken: the allocation minus what is spent and
  /// the payments not taken yet up to this one. Negative when overspent.
  final Money availableAfter;

  /// The envelope's status after this payment (ADR 0003, ADR 0010).
  final EnvelopeStatus statusAfter;

  /// The share of the allocation used after this payment, in percent,
  /// rounded down; null when the envelope has no allocation.
  final int? usedPercentAfter;

  /// How much the envelope is over by, for an overspent one; null otherwise.
  Money? get overBy =>
      statusAfter == EnvelopeStatus.overspent ? -availableAfter : null;
}

/// A subscription whose current commitment ends or renews soon (spec 0011,
/// R9; spec 0012, R8).
final class SubscriptionReminder extends PlannedNotification {
  const SubscriptionReminder({
    required super.date,
    required super.hour,
    required super.minute,
    required this.ruleId,
    required this.name,
    required this.commitmentEnd,
    required this.renews,
    required this.daysBefore,
  });

  @override
  NotificationKind get kind => NotificationKind.subscriptions;

  final String ruleId;
  final String name;

  /// The day the commitment ends or renews.
  final CalendarDate commitmentEnd;

  /// It renews on [commitmentEnd] ("renews on"), rather than ending
  /// ("commitment ends on").
  final bool renews;

  /// 30 or 7: how many days before [commitmentEnd] it is sent.
  final int daysBefore;
}

/// An envelope that became near the limit or overspent after a change the
/// person did not make (spec 0012, R6).
final class EnvelopeAlert {
  const EnvelopeAlert({
    required this.envelope,
    required this.status,
    required this.available,
    required this.period,
  });

  final Envelope envelope;

  /// [EnvelopeStatus.nearLimit] or [EnvelopeStatus.overspent].
  final EnvelopeStatus status;

  /// What is left: positive near the limit, negative when overspent.
  final Money available;

  /// The period it is about: an envelope is notified once per envelope,
  /// status and period.
  final BudgetPeriod period;

  /// How much the envelope is over by, when overspent.
  Money get overBy => -available;
}

/// The notifications Envelo schedules from the budget (spec 0012). Pure
/// functions: the budget, the settings and today are passed in.
abstract final class NotificationPlanner {
  /// How many days ahead notifications are scheduled, today included (R4,
  /// ADR 0011).
  static const horizonDays = 30;

  /// How many days before a commitment end its reminders are sent (spec
  /// 0011, R9).
  static const reminderDays = [30, 7];

  /// The notifications to send from [today] to [horizonDays] − 1 days after
  /// it, in the order they are sent: the upcoming payments of each day
  /// (R5) and the subscription reminders (R8), as [settings] asks.
  ///
  /// Those of [today] are included whatever their time: the app leaves out
  /// those whose time has passed. Envelope alerts (R6) are not scheduled:
  /// see [alertsAfterPosting].
  static List<PlannedNotification> plan(
    BudgetData data,
    NotificationSettings settings, {
    required CalendarDate today,
    int horizonDays = horizonDays,
  }) {
    if (!settings.enabled || horizonDays <= 0) return const [];
    final last = today.addDays(horizonDays - 1);
    final archived = {
      for (final e in data.envelopes)
        if (e.archivedOn != null) e.id,
    };
    final notifications = <PlannedNotification>[
      if (settings.sends(NotificationKind.upcomingPayments))
        ..._upcomingPayments(data, settings, today, last, archived),
      if (settings.sends(NotificationKind.subscriptions))
        ..._reminders(data, settings, today, last, archived),
    ];
    notifications.sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      if (byDate != 0) return byDate;
      return a.kind.index.compareTo(b.kind.index);
    });
    return notifications;
  }

  /// The envelopes of the period that became near the limit or overspent
  /// between [before] and [after], the same period seen before and after a
  /// change (R6). Archived envelopes are left out (R7).
  static List<EnvelopeAlert> envelopeAlerts(
    PeriodSummary before,
    PeriodSummary after,
  ) {
    final statusBefore = {
      for (final s in before.envelopes) s.envelope.id: s.status,
    };
    return [
      for (final s in after.envelopes)
        if (s.envelope.archivedOn == null &&
            s.status != EnvelopeStatus.onTrack &&
            s.status != (statusBefore[s.envelope.id] ?? EnvelopeStatus.onTrack))
          EnvelopeAlert(
            envelope: s.envelope,
            status: s.status,
            available: s.available,
            period: after.period,
          ),
    ];
  }

  /// The envelope alerts of posting [posted], the recurring payments due by
  /// [today] ([BudgetEngine.occurrencesToPost]), in [data] as it was before
  /// they were posted (R6).
  ///
  /// The current period is compared without these payments, and with them
  /// taken: a payment that leaves its envelope overspent is notified, one
  /// that uses it exactly in full is not (ADR 0010). Other periods are not
  /// looked at.
  static List<EnvelopeAlert> alertsAfterPosting(
    BudgetData data,
    List<Transaction> posted, {
    required CalendarDate today,
  }) {
    final period = data.periodRule.periodContaining(today);
    final inPeriod = [
      for (final t in posted)
        if (period.contains(t.date)) t,
    ];
    if (inPeriod.isEmpty) return const [];
    final ids = {for (final t in inPeriod) t.id};
    final without = _copy(
      data,
      transactions: [
        for (final t in data.transactions)
          if (!ids.contains(t.id)) t,
      ],
      dismissed: {...data.dismissedOccurrenceIds, ...ids},
    );
    final withThem = _copy(
      data,
      transactions: [
        for (final t in data.transactions)
          if (!ids.contains(t.id)) t,
        ...inPeriod,
      ],
      dismissed: data.dismissedOccurrenceIds.difference(ids),
    );
    return envelopeAlerts(
      BudgetEngine.summarize(without, period, today: today),
      BudgetEngine.summarize(withThem, period, today: today),
    );
  }

  static Iterable<UpcomingPaymentsNotification> _upcomingPayments(
    BudgetData data,
    NotificationSettings settings,
    CalendarDate today,
    CalendarDate last,
    Set<String> archived,
  ) sync* {
    final offset = settings.noticeDay == PaymentNoticeDay.dayBefore ? 1 : 0;
    final transactions = {for (final t in data.transactions) t.id: t};
    final envelopes = {for (final e in data.envelopes) e.id: e};
    final byDay = <CalendarDate, List<_Payment>>{};
    for (final rule in data.recurringRules) {
      final occurrences = rule.occurrencesBetween(
        today.addDays(offset),
        last.addDays(offset),
      );
      for (final occurrence in occurrences) {
        final id = occurrence.transactionId;
        if (data.dismissedOccurrenceIds.contains(id)) continue;
        // Taken already, on the day: as it was posted.
        final posted = transactions[id];
        final envelopeId = posted?.envelopeId ?? rule.envelopeId;
        final envelope = envelopes[envelopeId];
        if (envelope == null || archived.contains(envelopeId)) continue;
        (byDay[occurrence.dueDate] ??= []).add(
          _Payment(
            rule: rule,
            dueDate: occurrence.dueDate,
            amount: posted?.amount ?? occurrence.amount,
            envelope: envelope,
            posted: posted != null,
          ),
        );
      }
    }

    final effects = _Effects(data, today);
    final days = byDay.keys.toList()..sort();
    for (final day in days) {
      final payments = byDay[day]!..sort(_Payment.compare);
      yield UpcomingPaymentsNotification(
        date: day.addDays(-offset),
        hour: settings.hour,
        minute: settings.minute,
        dueDate: day,
        payments: [for (final p in payments) effects.of(p)],
        total: Money.sum(payments.map((p) => p.amount), data.currency),
      );
    }
  }

  static Iterable<SubscriptionReminder> _reminders(
    BudgetData data,
    NotificationSettings settings,
    CalendarDate today,
    CalendarDate last,
    Set<String> archived,
  ) sync* {
    for (final rule in data.recurringRules) {
      if (!rule.isSubscription || archived.contains(rule.envelopeId)) continue;
      final renews = rule.renewalMonths != null;
      var end = rule.currentCommitmentEnd(today);
      while (end != null) {
        // Stopped by then: nothing to cancel or renegotiate.
        if (rule.endDate != null && rule.endDate! <= end) break;
        if (end.addDays(-reminderDays.first) > last) break;
        for (final days in reminderDays) {
          final date = end.addDays(-days);
          if (date < today || date > last) continue;
          yield SubscriptionReminder(
            date: date,
            hour: settings.hour,
            minute: settings.minute,
            ruleId: rule.id,
            name: rule.name,
            commitmentEnd: end,
            renews: renews,
            daysBefore: days,
          );
        }
        if (!renews) break;
        // The renewal after it: its reminders may fall in the range too.
        end = rule.currentCommitmentEnd(end.addDays(1));
      }
    }
  }

  static BudgetData _copy(
    BudgetData data, {
    required List<Transaction> transactions,
    required Set<String> dismissed,
  }) => BudgetData(
    currency: data.currency,
    periodRule: data.periodRule,
    envelopes: data.envelopes,
    allocations: data.allocations,
    incomes: data.incomes,
    incomeAmounts: data.incomeAmounts,
    incomeOverrides: data.incomeOverrides,
    transactions: transactions,
    recurringRules: data.recurringRules,
    dismissedOccurrenceIds: dismissed,
  );
}

/// A payment of the range, before its effect is known.
final class _Payment {
  const _Payment({
    required this.rule,
    required this.dueDate,
    required this.amount,
    required this.envelope,
    required this.posted,
  });

  final RecurringRule rule;
  final CalendarDate dueDate;
  final Money amount;
  final Envelope envelope;

  /// Already posted as a transaction (due today, "on the day").
  final bool posted;

  /// The order payments are taken in: by due date, largest first, then by
  /// name.
  static int compare(_Payment a, _Payment b) =>
      _order(a.dueDate, a.amount, a.rule, b.dueDate, b.amount, b.rule);
}

int _order(
  CalendarDate dateA,
  Money amountA,
  RecurringRule ruleA,
  CalendarDate dateB,
  Money amountB,
  RecurringRule ruleB,
) {
  final byDate = dateA.compareTo(dateB);
  if (byDate != 0) return byDate;
  final byAmount = amountB.minor.compareTo(amountA.minor);
  if (byAmount != 0) return byAmount;
  final byName = ruleA.name.compareTo(ruleB.name);
  return byName != 0 ? byName : ruleA.id.compareTo(ruleB.id);
}

/// The effect of each payment on its envelope, period by period: what is
/// spent in the period, plus the payments of the period not taken yet up to
/// and including this one, in the order they are taken.
final class _Effects {
  _Effects(this.data, this.today);

  final BudgetData data;
  final CalendarDate today;
  final _summaries = <BudgetPeriod, Map<String, EnvelopeSummary>>{};
  final _unposted = <BudgetPeriod, List<RecurringOccurrence>>{};

  UpcomingPayment of(_Payment payment) {
    final period = data.periodRule.periodContaining(payment.dueDate);
    final summaries = _summaries[period] ??= {
      for (final s in BudgetEngine.summarize(
        data,
        period,
        today: today,
      ).envelopes)
        s.envelope.id: s,
    };
    final unposted = _unposted[period] ??= BudgetEngine.upcomingOccurrences(
      data,
      period,
    );
    final envelopeId = payment.envelope.id;
    final summary = summaries[envelopeId];
    final zero = Money.zero(data.currency);
    final allocated = summary?.allocated ?? zero;
    var used = summary?.spent ?? zero;
    for (final o in unposted) {
      if (o.rule.envelopeId != envelopeId) continue;
      final before =
          _order(
            o.dueDate,
            o.amount,
            o.rule,
            payment.dueDate,
            payment.amount,
            payment.rule,
          ) <=
          0;
      if (before) used += o.amount;
    }
    final after = EnvelopeSummary(
      envelope: payment.envelope,
      allocated: allocated,
      spent: used,
      upcoming: zero,
    );
    return UpcomingPayment(
      ruleId: payment.rule.id,
      name: payment.rule.name,
      amount: payment.amount,
      envelope: payment.envelope,
      availableAfter: after.available,
      statusAfter: after.status,
      usedPercentAfter: allocated.minor > 0
          ? used.minor * 100 ~/ allocated.minor
          : null,
    );
  }
}
