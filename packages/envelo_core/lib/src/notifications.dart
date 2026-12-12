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

/// How often notifications come (spec 0015, R7).
enum NotificationPace {
  /// At most one notification a day, on the days with something to say
  /// (R9). The default.
  everyDay,

  /// One summary on Monday about the week, and nothing else (R11).
  weeklySummary,

  /// Only payments that leave an envelope overspent, subscription
  /// reminders and overspent envelopes (R15).
  onlyWhatMatters,
}

/// The three kinds of notification, one switch each (spec 0012, R1). The
/// pace says how often, the kinds say about what (spec 0015, R8).
enum NotificationKind {
  /// Recurring payments taken tomorrow, or today (R5).
  upcomingPayments,

  /// An envelope near the limit or overspent after a change the person did
  /// not make (R6).
  envelopes,

  /// A subscription's commitment ends or renews soon (R8; spec 0011, R9).
  subscriptions,
}

/// The Android channels notifications are sent in, so that people can tune
/// each one in the phone's settings (spec 0012, R9; spec 0015, R17).
enum NotificationChannel {
  /// Payments of a day, alone or with the day's reminders.
  upcomingPayments,

  /// Envelope alerts (spec 0012, R6).
  envelopes,

  /// Subscription reminders, on a day without payments.
  subscriptions,

  /// The Monday summary (spec 0015, R11).
  weeklySummary,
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
    this.pace = NotificationPace.everyDay,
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

  /// How often notifications come (spec 0015, R7).
  final NotificationPace pace;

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

  /// Whether an envelope alert for an envelope now in [status] is sent
  /// (spec 0012, R6): never in the weekly summary (spec 0015, R11), only
  /// for an overspent envelope in Only what matters (R15).
  bool sendsAlert(EnvelopeStatus status) =>
      sends(NotificationKind.envelopes) &&
      status != EnvelopeStatus.onTrack &&
      switch (pace) {
        NotificationPace.everyDay => true,
        NotificationPace.weeklySummary => false,
        NotificationPace.onlyWhatMatters => status == EnvelopeStatus.overspent,
      };

  NotificationSettings copyWith({
    bool? enabled,
    bool? upcomingPayments,
    bool? envelopes,
    bool? subscriptions,
    PaymentNoticeDay? noticeDay,
    NotificationPace? pace,
    int? hour,
    int? minute,
  }) => NotificationSettings(
    enabled: enabled ?? this.enabled,
    upcomingPayments: upcomingPayments ?? this.upcomingPayments,
    envelopes: envelopes ?? this.envelopes,
    subscriptions: subscriptions ?? this.subscriptions,
    noticeDay: noticeDay ?? this.noticeDay,
    pace: pace ?? this.pace,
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
      other.pace == pace &&
      other.hour == hour &&
      other.minute == minute;

  @override
  int get hashCode => Object.hash(
    enabled,
    upcomingPayments,
    envelopes,
    subscriptions,
    noticeDay,
    pace,
    hour,
    minute,
  );
}

/// What one kind of notification has to say on a day, as spec 0012 plans
/// it: the payments of a day, or a subscription reminder. The pace combines
/// them into the [ScheduledNotification]s the phone shows (spec 0015).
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

  /// The envelopes these payments leave overspent, in the order of the
  /// payments, each with how much it is over by once its last payment of
  /// the day is taken (spec 0015, R15).
  List<EnvelopeOver> get envelopesOver {
    final last = <String, UpcomingPayment>{};
    for (final payment in payments) {
      last[payment.envelope.id] = payment;
    }
    return [
      for (final payment in last.values)
        if (payment.overBy case final overBy?)
          EnvelopeOver(payment.envelope, overBy),
    ];
  }
}

/// An envelope a day's payments leave overspent, and by how much.
final class EnvelopeOver {
  const EnvelopeOver(this.envelope, this.overBy);

  final Envelope envelope;
  final Money overBy;
}

/// One payment of an [UpcomingPaymentsNotification], with its effect on its
/// envelope.
final class UpcomingPayment {
  const UpcomingPayment({
    required this.ruleId,
    required this.name,
    required this.dueDate,
    required this.amount,
    required this.envelope,
    required this.availableAfter,
    required this.statusAfter,
    required this.usedPercentAfter,
  });

  final String ruleId;
  final String name;

  /// The day it is taken.
  final CalendarDate dueDate;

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

/// A notification to schedule on the phone, as plain data: when it is sent
/// and what it says. The app writes its text, in the app's language
/// (spec 0015).
sealed class ScheduledNotification {
  const ScheduledNotification({
    required this.date,
    required this.hour,
    required this.minute,
  });

  /// The Android channel it is sent in (spec 0015, R17).
  NotificationChannel get channel;

  /// The local day it is sent on.
  final CalendarDate date;

  /// The local time it is sent at.
  final int hour;
  final int minute;
}

/// The one notification of a day, Every day or Only what matters (spec
/// 0015, R9, R15): the payments of the day, its subscription reminders, or
/// both.
final class DayNotification extends ScheduledNotification {
  const DayNotification({
    required super.date,
    required super.hour,
    required super.minute,
    this.payments,
    this.reminders = const [],
    this.onlyOverspent = false,
  });

  /// The payments of the day (spec 0012, R5), if any. In Only what matters,
  /// only those of the envelopes they leave overspent.
  final UpcomingPaymentsNotification? payments;

  /// The subscription reminders of the day (spec 0012, R8), in the order
  /// of their commitment ends.
  final List<SubscriptionReminder> reminders;

  /// Only what matters: [payments] are about envelopes going over (R15),
  /// and its title says so.
  final bool onlyOverspent;

  @override
  NotificationChannel get channel => payments != null
      ? NotificationChannel.upcomingPayments
      : NotificationChannel.subscriptions;
}

/// The Monday summary of a week, Monday to Sunday (spec 0015, R11 to R13).
/// [date] is the Monday.
final class WeeklySummary extends ScheduledNotification {
  const WeeklySummary({
    required super.date,
    required super.hour,
    required super.minute,
    required this.payments,
    required this.total,
    required this.reminders,
    required this.envelopes,
  });

  @override
  NotificationChannel get channel => NotificationChannel.weeklySummary;

  /// The Sunday the week ends on.
  CalendarDate get weekEnd => date.addDays(6);

  /// The recurring payments due in the week, by date, largest first, each
  /// with its effect on its envelope.
  final List<UpcomingPayment> payments;

  /// What [payments] add up to.
  final Money total;

  /// The subscription reminders dated in the week.
  final List<SubscriptionReminder> reminders;

  /// The envelopes near the limit or overspent as of the Monday, in display
  /// order: only in the first summary after scheduling (R13).
  final List<EnvelopeAlert> envelopes;
}

/// The notifications Envelo schedules from the budget (spec 0012, spec
/// 0015). Pure functions: the budget, the settings and today are passed in.
abstract final class NotificationPlanner {
  /// How many days ahead notifications are scheduled, today included (R4,
  /// ADR 0011).
  static const horizonDays = 30;

  /// How many days before a commitment end its reminders are sent (spec
  /// 0011, R9).
  static const reminderDays = [30, 7];

  /// What the phone is to show from [today] to [horizonDays] − 1 days after
  /// it, as the pace of [settings] combines it (spec 0015), in the order it
  /// is sent:
  /// - Every day: at most one [DayNotification] a day, the payments and the
  ///   reminders of that day (R9);
  /// - Weekly summary: one [WeeklySummary] for each Monday whose week has
  ///   something to say (R11 to R13);
  /// - Only what matters: at most one [DayNotification] a day, with only
  ///   the payments that leave their envelope overspent, and the reminders
  ///   (R15).
  ///
  /// [now], the time of day, leaves out those of [today] whose time has
  /// passed, as the phone would (R13); without it, they are included.
  /// Envelope alerts are not scheduled: see [alertsAfterPosting] and
  /// [NotificationSettings.sendsAlert].
  static List<ScheduledNotification> toSchedule(
    BudgetData data,
    NotificationSettings settings, {
    required CalendarDate today,
    ({int hour, int minute})? now,
    int horizonDays = horizonDays,
  }) {
    if (!settings.enabled || horizonDays <= 0) return const [];
    final last = today.addDays(horizonDays - 1);
    final passed =
        now != null &&
        settings.hour * 60 + settings.minute <= now.hour * 60 + now.minute;
    final from = passed ? today.addDays(1) : today;
    if (from > last) return const [];
    return switch (settings.pace) {
      NotificationPace.everyDay => _daily(
        data,
        settings,
        today,
        from,
        last,
        onlyOverspent: false,
      ),
      NotificationPace.onlyWhatMatters => _daily(
        data,
        settings,
        today,
        from,
        last,
        onlyOverspent: true,
      ),
      NotificationPace.weeklySummary => _weekly(
        data,
        settings,
        today,
        from,
        last,
      ),
    };
  }

  /// The notifications of each kind, apart, as spec 0012 plans them, from
  /// [today] to [horizonDays] − 1 days after it, in the order they are
  /// sent: the upcoming payments of each day (R5) and the subscription
  /// reminders (R8), as [settings] asks. [toSchedule] combines them by
  /// pace.
  ///
  /// Those of [today] are included whatever their time. Envelope alerts
  /// (R6) are not scheduled: see [alertsAfterPosting].
  static List<PlannedNotification> plan(
    BudgetData data,
    NotificationSettings settings, {
    required CalendarDate today,
    int horizonDays = horizonDays,
  }) {
    if (!settings.enabled || horizonDays <= 0) return const [];
    return _plan(data, settings, today, today, today.addDays(horizonDays - 1));
  }

  /// Whether the budget has a recurring payment that is not ended, in an
  /// envelope that is not archived: the first notification would have
  /// something to say, so Home may invite to turn them on (spec 0015, R1).
  static bool hasPaymentsToAnnounce(
    BudgetData data, {
    required CalendarDate today,
  }) {
    final archived = _archived(data);
    return data.recurringRules.any(
      (rule) =>
          !archived.contains(rule.envelopeId) &&
          (rule.endDate == null || rule.endDate! >= today),
    );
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

  /// [plan] from [from] to [last]; the effects on the envelopes as seen on
  /// [today].
  static List<PlannedNotification> _plan(
    BudgetData data,
    NotificationSettings settings,
    CalendarDate today,
    CalendarDate from,
    CalendarDate last,
  ) {
    final archived = _archived(data);
    final notifications = <PlannedNotification>[
      if (settings.sends(NotificationKind.upcomingPayments))
        ..._upcomingPayments(data, settings, today, from, last, archived),
      if (settings.sends(NotificationKind.subscriptions))
        ..._reminders(data, settings, from, last, archived),
    ];
    notifications.sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      if (byDate != 0) return byDate;
      return a.kind.index.compareTo(b.kind.index);
    });
    return notifications;
  }

  /// Every day and Only what matters: the notifications of [_plan], one a
  /// day (spec 0015, R9, R15).
  static List<DayNotification> _daily(
    BudgetData data,
    NotificationSettings settings,
    CalendarDate today,
    CalendarDate from,
    CalendarDate last, {
    required bool onlyOverspent,
  }) {
    final byDay = <CalendarDate, List<PlannedNotification>>{};
    for (final planned in _plan(data, settings, today, from, last)) {
      (byDay[planned.date] ??= []).add(planned);
    }
    final days = byDay.keys.toList()..sort();
    return [
      for (final day in days)
        ?_day(byDay[day]!, data.currency, onlyOverspent: onlyOverspent),
    ];
  }

  static DayNotification? _day(
    List<PlannedNotification> planned,
    Currency currency, {
    required bool onlyOverspent,
  }) {
    var payments = planned
        .whereType<UpcomingPaymentsNotification>()
        .firstOrNull;
    if (onlyOverspent && payments != null) {
      payments = _overspentOnly(payments, currency);
    }
    final reminders = planned.whereType<SubscriptionReminder>().toList()
      ..sort(_reminderOrder);
    if (payments == null && reminders.isEmpty) return null;
    final first = planned.first;
    return DayNotification(
      date: first.date,
      hour: first.hour,
      minute: first.minute,
      payments: payments,
      reminders: reminders,
      onlyOverspent: onlyOverspent,
    );
  }

  /// Only what matters: the payments of the envelopes they leave
  /// overspent, all of that day's in each; null when none does (R15).
  static UpcomingPaymentsNotification? _overspentOnly(
    UpcomingPaymentsNotification notification,
    Currency currency,
  ) {
    final over = {for (final e in notification.envelopesOver) e.envelope.id};
    if (over.isEmpty) return null;
    final kept = [
      for (final p in notification.payments)
        if (over.contains(p.envelope.id)) p,
    ];
    return UpcomingPaymentsNotification(
      date: notification.date,
      hour: notification.hour,
      minute: notification.minute,
      dueDate: notification.dueDate,
      payments: kept,
      total: Money.sum(kept.map((p) => p.amount), currency),
    );
  }

  /// Weekly summary: one notification each Monday from [from] to [last],
  /// about its week to Sunday (spec 0015, R11 to R13).
  static List<WeeklySummary> _weekly(
    BudgetData data,
    NotificationSettings settings,
    CalendarDate today,
    CalendarDate from,
    CalendarDate last,
  ) {
    final mondays = [
      for (var day = from; day <= last; day = day.addDays(1))
        if (day.weekday == DateTime.monday) day,
    ];
    if (mondays.isEmpty) return const [];
    // A week may end after the horizon: counted to its Sunday (R13).
    final weeksEnd = mondays.last.addDays(6);
    final archived = _archived(data);
    final effects = _Effects(data, today);
    final payments = settings.sends(NotificationKind.upcomingPayments)
        ? [
            for (final p in _payments(data, mondays.first, weeksEnd, archived))
              effects.of(p),
          ]
        : const <UpcomingPayment>[];
    final reminders = settings.sends(NotificationKind.subscriptions)
        ? (_reminders(
            data,
            settings,
            mondays.first,
            weeksEnd,
            archived,
          ).toList()..sort(_reminderOrder))
        : const <SubscriptionReminder>[];
    // Only in the first summary: later ones would be weeks old (R13).
    final envelopes = settings.sends(NotificationKind.envelopes)
        ? _toWatch(data, mondays.first, today)
        : const <EnvelopeAlert>[];
    final summaries = <WeeklySummary>[];
    for (final monday in mondays) {
      final sunday = monday.addDays(6);
      bool inWeek(CalendarDate date) => date >= monday && date <= sunday;
      final weekPayments = [
        for (final p in payments)
          if (inWeek(p.dueDate)) p,
      ];
      final weekReminders = [
        for (final r in reminders)
          if (inWeek(r.date)) r,
      ];
      final watch = monday == mondays.first
          ? envelopes
          : const <EnvelopeAlert>[];
      if (weekPayments.isEmpty && weekReminders.isEmpty && watch.isEmpty) {
        continue;
      }
      summaries.add(
        WeeklySummary(
          date: monday,
          hour: settings.hour,
          minute: settings.minute,
          payments: weekPayments,
          total: Money.sum(weekPayments.map((p) => p.amount), data.currency),
          reminders: weekReminders,
          envelopes: watch,
        ),
      );
    }
    return summaries;
  }

  /// The envelopes near the limit or overspent in the period of [monday],
  /// as of that Monday: what is spent on [today], plus the recurring
  /// payments due up to the Monday. Archived envelopes are left out (R11).
  static List<EnvelopeAlert> _toWatch(
    BudgetData data,
    CalendarDate monday,
    CalendarDate today,
  ) {
    final period = data.periodRule.periodContaining(monday);
    final zero = Money.zero(data.currency);
    final dueByMonday = <String, Money>{};
    for (final o in BudgetEngine.upcomingOccurrences(data, period)) {
      if (o.dueDate > monday) continue;
      dueByMonday.update(
        o.rule.envelopeId,
        (due) => due + o.amount,
        ifAbsent: () => o.amount,
      );
    }
    final alerts = <EnvelopeAlert>[];
    for (final s in BudgetEngine.summarize(
      data,
      period,
      today: today,
    ).envelopes) {
      if (s.envelope.archivedOn != null) continue;
      final asOfMonday = EnvelopeSummary(
        envelope: s.envelope,
        allocated: s.allocated,
        spent: s.spent + (dueByMonday[s.envelope.id] ?? zero),
        upcoming: zero,
      );
      if (asOfMonday.status == EnvelopeStatus.onTrack) continue;
      alerts.add(
        EnvelopeAlert(
          envelope: s.envelope,
          status: asOfMonday.status,
          available: asOfMonday.available,
          period: period,
        ),
      );
    }
    return alerts;
  }

  static Set<String> _archived(BudgetData data) => {
    for (final e in data.envelopes)
      if (e.archivedOn != null) e.id,
  };

  /// Reminders by date, then by the day their commitment ends, then by
  /// name.
  static int _reminderOrder(SubscriptionReminder a, SubscriptionReminder b) {
    final byDate = a.date.compareTo(b.date);
    if (byDate != 0) return byDate;
    final byEnd = a.commitmentEnd.compareTo(b.commitmentEnd);
    if (byEnd != 0) return byEnd;
    final byName = a.name.compareTo(b.name);
    return byName != 0 ? byName : a.ruleId.compareTo(b.ruleId);
  }

  /// The recurring payments due from [from] to [to], in the order they are
  /// taken; ended ones and those of archived envelopes are left out.
  static List<_Payment> _payments(
    BudgetData data,
    CalendarDate from,
    CalendarDate to,
    Set<String> archived,
  ) {
    final transactions = {for (final t in data.transactions) t.id: t};
    final envelopes = {for (final e in data.envelopes) e.id: e};
    final payments = <_Payment>[];
    for (final rule in data.recurringRules) {
      for (final occurrence in rule.occurrencesBetween(from, to)) {
        final id = occurrence.transactionId;
        if (data.dismissedOccurrenceIds.contains(id)) continue;
        // Taken already, on the day: as it was posted.
        final posted = transactions[id];
        final envelopeId = posted?.envelopeId ?? rule.envelopeId;
        final envelope = envelopes[envelopeId];
        if (envelope == null || archived.contains(envelopeId)) continue;
        payments.add(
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
    return payments..sort(_Payment.compare);
  }

  static Iterable<UpcomingPaymentsNotification> _upcomingPayments(
    BudgetData data,
    NotificationSettings settings,
    CalendarDate today,
    CalendarDate from,
    CalendarDate last,
    Set<String> archived,
  ) sync* {
    final offset = settings.noticeDay == PaymentNoticeDay.dayBefore ? 1 : 0;
    final byDay = <CalendarDate, List<_Payment>>{};
    for (final payment in _payments(
      data,
      from.addDays(offset),
      last.addDays(offset),
      archived,
    )) {
      (byDay[payment.dueDate] ??= []).add(payment);
    }

    final effects = _Effects(data, today);
    final days = byDay.keys.toList()..sort();
    for (final day in days) {
      final payments = byDay[day]!;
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

  /// The reminders dated from [from] to [last].
  static Iterable<SubscriptionReminder> _reminders(
    BudgetData data,
    NotificationSettings settings,
    CalendarDate from,
    CalendarDate last,
    Set<String> archived,
  ) sync* {
    for (final rule in data.recurringRules) {
      if (!rule.isSubscription || archived.contains(rule.envelopeId)) continue;
      final renews = rule.renewalMonths != null;
      var end = rule.currentCommitmentEnd(from);
      while (end != null) {
        // Stopped by then: nothing to cancel or renegotiate.
        if (rule.endDate != null && rule.endDate! <= end) break;
        if (end.addDays(-reminderDays.first) > last) break;
        for (final days in reminderDays) {
          final date = end.addDays(-days);
          if (date < from || date > last) continue;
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
      dueDate: payment.dueDate,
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
