import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../l10n/app_localizations.dart';
import '../../settings/app_settings.dart';
import '../../theme/motion.dart';
import '../../theme/tokens.dart';
import '../setup/onboarding_screen.dart';
import 'intro_features.dart';
import 'intro_pictures.dart';

/// Whether the intro slides have been seen on this device (spec 0006,
/// R1). A device setting, not synced, not in backups.
final introSeenProvider = NotifierProvider<IntroSeenController, bool>(
  IntroSeenController.new,
);

class IntroSeenController extends Notifier<bool> {
  static const key = 'intro.seen';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  bool build() => _prefs.getBool(key) ?? false;

  /// The last slide was passed: Welcome from now on.
  Future<void> markSeen() async {
    state = true;
    await _prefs.setBool(key, true);
  }
}

/// The first screen while no budget exists: the intro slides the first
/// time (spec 0006), then Welcome and the quick start (spec 0003). A device
/// with a budget never comes here, so never sees the slides (R1).
class SetupGate extends ConsumerWidget {
  const SetupGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(introSeenProvider)
      ? const OnboardingScreen()
      : const IntroScreen();
}

/// Four slides, swiped or with "Next", no way to skip them (R2, R3).
class IntroScreen extends ConsumerStatefulWidget {
  const IntroScreen({super.key});

  @override
  ConsumerState<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends ConsumerState<IntroScreen> {
  final _pages = PageController();
  int _page = 0;

  /// The slides whose picture has started: it plays once, when its slide
  /// is the current one (R5).
  final _started = <int>{0};

  bool get _isLast => _page == introFeatures.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _show(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 350),
        curve: Motion.curve,
      );
    }
  }

  void _next() {
    if (_isLast) {
      ref.read(introSeenProvider.notifier).markSeen();
    } else {
      _show(_page + 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      // The phone's back button goes to the previous slide; on the first
      // one, it closes the app as usual.
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _show(_page - 1);
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                children: [
                  Expanded(
                    child: PageView.builder(
                      controller: _pages,
                      itemCount: introFeatures.length,
                      onPageChanged: (page) => setState(() {
                        _page = page;
                        _started.add(page);
                      }),
                      itemBuilder: (context, index) =>
                          _Slide(index: index, play: _started.contains(index)),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.xl,
                      Space.s,
                      Space.xl,
                      Space.l,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ExcludeSemantics(
                          child: _Dots(
                            count: introFeatures.length,
                            current: _page,
                          ),
                        ),
                        const SizedBox(height: Space.l),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(56),
                          ),
                          onPressed: _next,
                          child: Text(
                            _isLast ? l10n.introContinue : l10n.introNext,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One slide: its moving picture, then its title and text (R4). The
/// picture shrinks first; the text scrolls when it does not fit.
class _Slide extends StatelessWidget {
  const _Slide({required this.index, required this.play});

  final int index;
  final bool play;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final feature = introFeatures[index];
    return LayoutBuilder(
      builder: (context, constraints) {
        final pictureHeight = (constraints.maxHeight * 0.55).clamp(
          120.0,
          340.0,
        );
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: Space.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: Space.xl),
              SizedBox(
                height: pictureHeight,
                child: ExcludeSemantics(
                  child: IntroPicture(index: index, play: play),
                ),
              ),
              const SizedBox(height: Space.xl),
              Semantics(
                container: true,
                label: l10n.introSlideLabel(index + 1, introFeatures.length),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.5,
                        child: Text(
                          feature.title(l10n),
                          style: theme.textTheme.headlineMedium,
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.m),
                    Text(
                      feature.body(l10n),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Space.l),
            ],
          ),
        );
      },
    );
  }
}

/// Which slide is shown, as a row of dots: the current one is a longer
/// capsule (R7).
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: Motion.of(context, Motion.medium),
            curve: Motion.curve,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == current ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == current ? colors.primary : colors.outlineVariant,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}
