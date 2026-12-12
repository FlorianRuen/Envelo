import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_localizations.dart';
import 'data/providers.dart';
import 'notifications/notification_scheduler.dart';
import 'notifications/notification_settings.dart';
import 'routing/router.dart';
import 'settings/app_settings.dart';
import 'theme/app_theme.dart';
import 'updates/update_prompt.dart';

class EnveloApp extends ConsumerStatefulWidget {
  const EnveloApp({super.key});

  @override
  ConsumerState<EnveloApp> createState() => _EnveloAppState();
}

class _EnveloAppState extends ConsumerState<EnveloApp> {
  // Kept across rebuilds so changing the theme or language keeps the
  // current screen.
  final _setupStatus = SetupStatus();
  late final GoRouter _router = buildRouter(_setupStatus);

  @override
  void initState() {
    super.initState();
    ref.listenManual(snapshotProvider, (previous, next) {
      if (next case AsyncData(:final value)) {
        _setupStatus.value = value != null;
        _openNotificationRoute();
      }
    }, fireImmediately: true);
    // A tapped notification opens its screen (spec 0012, R10).
    ref.listenManual(notificationRouteProvider, (previous, next) {
      if (next != null) _openNotificationRoute();
    });
  }

  /// Opens the screen of the notification tapped, once the budget is
  /// loaded.
  void _openNotificationRoute() {
    if (_setupStatus.value != true) return;
    if (ref.read(notificationRouteProvider) == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final route = ref.read(notificationRouteProvider.notifier).take();
      if (route == null) return;
      if (route.startsWith('/envelope/')) {
        // Above home, for the back button.
        _router.go(Routes.home);
        unawaited(_router.push<void>(route));
      } else {
        _router.go(route);
      }
    });
  }

  @override
  void dispose() {
    _router.dispose();
    _setupStatus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    ref.watch(occurrencePosterProvider);
    ref.watch(notificationSchedulerProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      locale: settings.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: _router,
      builder: (context, child) => _WithoutAnimations(
        child: UpdatePrompt(
          onUpdate: () => _router.go(Routes.settings),
          child: child!,
        ),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}

/// With Android's "remove animations" setting, screens change at once
/// rather than sliding or fading (spec 0002, R20). The app's own widgets
/// follow the same setting through `Motion.of`.
class _WithoutAnimations extends StatelessWidget {
  const _WithoutAnimations({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!MediaQuery.disableAnimationsOf(context)) return child;
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            for (final platform in TargetPlatform.values)
              platform: const _InstantPageTransitionsBuilder(),
          },
        ),
      ),
      child: child,
    );
  }
}

class _InstantPageTransitionsBuilder extends PageTransitionsBuilder {
  const _InstantPageTransitionsBuilder();

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Duration get reverseTransitionDuration => Duration.zero;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}
