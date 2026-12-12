import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../features/envelopes/envelope_screen.dart';
import '../features/envelopes/envelopes_screen.dart';
import '../features/home/finish_setup.dart';
import '../features/intro/intro_screen.dart';
import '../features/home/home_screen.dart';
import '../features/household/household_screen.dart';
import '../features/import/import_screen.dart';
import '../features/import/review_screen.dart';
import '../features/recurring/recurring_screen.dart';
import '../features/settings/about_screen.dart';
import '../features/settings/data_backup_screen.dart';
import '../features/settings/notifications_screen.dart';
import '../features/reports/reports_screen.dart';

import '../features/settings/settings_screen.dart';
import '../features/settings/support_screen.dart';
import '../features/transactions/transactions_screen.dart';
import '../shell/app_shell.dart';

abstract final class Routes {
  static const loading = '/loading';
  static const setup = '/setup';
  static const home = '/';
  static const envelopes = '/envelopes';
  static const transactions = '/transactions';
  static const recurring = '/recurring';

  /// Recurring, scrolled to its SUBSCRIPTIONS group (spec 0018, R9).
  static const subscriptions = '/recurring?view=subscriptions';
  static const settings = '/settings';
  static const reports = '/reports';
  static const household = '/settings/household';
  static const notifications = '/settings/notifications';

  /// Settings → Data and backup, with Import under it (spec 0014, R3).
  static const dataBackup = '/settings/data';
  static const importSources = '/settings/data/import';
  static const importBank = '/settings/data/import/bank';
  static const support = '/settings/support';
  static const about = '/settings/about';

  /// An envelope's screen (spec 0008, R10), above the navigation. [period]
  /// is the period an archived envelope opens on (spec 0013, R6); others
  /// follow the period of Home.
  static String envelope(String id, {CalendarDate? period}) =>
      '/envelope/${Uri.encodeComponent(id)}'
      '${period == null ? '' : '?period=$period'}';
}

/// Whether the budget exists: `null` while loading. The router sends people
/// to the setup assistant until it does.
class SetupStatus extends ValueNotifier<bool?> {
  SetupStatus() : super(null);
}

GoRouter buildRouter(SetupStatus status) {
  // Settings open above the navigation bar, from home (spec 0004, R7):
  // on the root navigator, with home under them for the back button.
  final root = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: root,
    initialLocation: Routes.home,
    refreshListenable: status,
    redirect: (context, state) {
      final location = state.matchedLocation;
      return switch (status.value) {
        null => location == Routes.loading ? null : Routes.loading,
        false => location == Routes.setup ? null : Routes.setup,
        true =>
          location == Routes.setup || location == Routes.loading
              ? Routes.home
              : null,
      };
    },
    routes: [
      GoRoute(
        path: Routes.loading,
        builder: (context, state) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(
        path: Routes.setup,
        // The intro slides the first time, then Welcome (spec 0006).
        builder: (context, state) => const SetupGate(),
      ),
      GoRoute(
        path: '/envelope/:id',
        builder: (context, state) => EnvelopeScreen(
          envelopeId: state.pathParameters['id']!,
          initialPeriodStart: _date(state.uri.queryParameters['period']),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: 'reports',
                    parentNavigatorKey: root,
                    builder: (context, state) => const ReportsScreen(),
                  ),
                  GoRoute(
                    path: 'settings',
                    parentNavigatorKey: root,
                    builder: (context, state) => const SettingsScreen(),
                    routes: [
                      GoRoute(
                        path: 'household',
                        parentNavigatorKey: root,
                        builder: (context, state) => const HouseholdScreen(),
                      ),
                      GoRoute(
                        path: 'notifications',
                        parentNavigatorKey: root,
                        builder: (context, state) =>
                            const NotificationsScreen(),
                      ),
                      GoRoute(
                        path: 'data',
                        parentNavigatorKey: root,
                        builder: (context, state) => const DataBackupScreen(),
                        routes: [
                          GoRoute(
                            path: 'import',
                            parentNavigatorKey: root,
                            builder: (context, state) => const ImportScreen(),
                            routes: [
                              GoRoute(
                                path: 'bank',
                                parentNavigatorKey: root,
                                builder: (context, state) =>
                                    const SettingsBankExport(),
                              ),
                            ],
                          ),
                        ],
                      ),
                      GoRoute(
                        path: 'support',
                        parentNavigatorKey: root,
                        builder: (context, state) => const SupportScreen(),
                      ),
                      GoRoute(
                        path: 'about',
                        parentNavigatorKey: root,
                        builder: (context, state) => const AboutScreen(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.envelopes,
                builder: (context, state) =>
                    const MarkEnvelopesSeen(child: EnvelopesScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.transactions,
                builder: (context, state) => TransactionsScreen(
                  envelopeId: state.uri.queryParameters['envelope'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.recurring,
                builder: (context, state) => RecurringScreen(
                  subscriptions:
                      state.uri.queryParameters['view'] == 'subscriptions',
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

CalendarDate? _date(String? iso) {
  if (iso == null) return null;
  try {
    return CalendarDate.parse(iso);
  } on FormatException {
    return null;
  } on ArgumentError {
    return null;
  }
}
