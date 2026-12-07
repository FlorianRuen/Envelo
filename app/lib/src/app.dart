import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_localizations.dart';
import 'data/providers.dart';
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
      }
    }, fireImmediately: true);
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
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      locale: settings.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: _router,
      builder: (context, child) => UpdatePrompt(
        onUpdate: () => _router.go(Routes.settings),
        child: child!,
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}
