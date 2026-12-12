import 'dart:async';

import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../notifications/notification_scheduler.dart';

/// The open database. Opened in `main()` and overridden in the
/// [ProviderScope]; tests override it with an in-memory database.
final databaseProvider = Provider<EnveloDatabase>(
  (ref) => throw UnimplementedError('Override in ProviderScope'),
);

final repositoryProvider = Provider<BudgetRepository>(
  (ref) => BudgetRepository(ref.watch(databaseProvider)),
);

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(ref.watch(databaseProvider)),
);

/// The whole budget, updated after every change. `null` until setup is
/// complete.
final snapshotProvider = StreamProvider<BudgetSnapshot?>(
  (ref) => ref.watch(repositoryProvider).watchSnapshot(),
);

/// Today's date, refreshed when the app comes back to the foreground and at
/// midnight, so periods and recurring payments roll over on their own.
final todayProvider = NotifierProvider<TodayController, CalendarDate>(
  TodayController.new,
);

class TodayController extends Notifier<CalendarDate> {
  /// Where today comes from; tests replace it.
  static CalendarDate Function() clock = CalendarDate.today;

  Timer? _midnight;

  @override
  CalendarDate build() {
    final listener = AppLifecycleListener(onResume: refresh);
    ref.onDispose(() {
      listener.dispose();
      _midnight?.cancel();
    });
    _scheduleMidnight();
    return clock();
  }

  void refresh() {
    final today = clock();
    if (today != state) state = today;
    _scheduleMidnight();
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(
      tomorrow.difference(now) + const Duration(seconds: 1),
      refresh,
    );
  }
}

/// The period shown on Home and Transactions. `null` follows the current
/// period.
final selectedPeriodStartProvider =
    NotifierProvider<SelectedPeriodController, CalendarDate?>(
      SelectedPeriodController.new,
    );

class SelectedPeriodController extends Notifier<CalendarDate?> {
  @override
  CalendarDate? build() => null;

  void show(BudgetPeriod period, {required BudgetPeriod current}) =>
      state = period == current ? null : period.start;

  void showCurrent() => state = null;
}

/// The period currently displayed.
final selectedPeriodProvider = Provider<BudgetPeriod?>((ref) {
  final snapshot = ref.watch(snapshotProvider).value;
  if (snapshot == null) return null;
  final today = ref.watch(todayProvider);
  final start = ref.watch(selectedPeriodStartProvider);
  return snapshot.periodOf(start ?? today);
});

/// The budget of the displayed period.
final periodSummaryProvider = Provider<PeriodSummary?>((ref) {
  final snapshot = ref.watch(snapshotProvider).value;
  final period = ref.watch(selectedPeriodProvider);
  if (snapshot == null || period == null) return null;
  return BudgetEngine.summarize(
    snapshot.data,
    period,
    today: ref.watch(todayProvider),
  );
});

/// Posts due recurring payments whenever the budget is ready and the day
/// changes (app start, return to the foreground, midnight). The envelopes
/// they leave near the limit or overspent are notified (spec 0012, R6).
final occurrencePosterProvider = Provider<void>((ref) {
  final ready = ref.watch(snapshotProvider.select((s) => s.value != null));
  final today = ref.watch(todayProvider);
  if (!ready) return;
  final before = ref.read(snapshotProvider).value!.data;
  final repository = ref.read(repositoryProvider);
  final scheduler = ref.read(notificationSchedulerProvider);
  unawaited(
    () async {
      final due = BudgetEngine.occurrencesToPost(before, today: today);
      await repository.postDueOccurrences(today: today);
      if (due.isNotEmpty) {
        await scheduler.afterAutomaticPosting(before, due, today: today);
      }
    }().catchError((Object error, StackTrace stack) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack),
      );
    }),
  );
});
