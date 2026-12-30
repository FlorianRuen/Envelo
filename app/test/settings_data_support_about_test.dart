// Spec 0014: Settings, the Data and backup page with Reset everything, the
// Support page and About; links open in another app (ADR 0012).
import 'dart:io';

import 'package:envelo/src/app.dart';
import 'package:envelo/src/features/intro/intro_screen.dart';
import 'package:envelo/src/features/settings/backup_actions.dart';
import 'package:envelo/src/links/links.dart';
import 'package:envelo/src/notifications/local_notifications.dart';
import 'package:envelo/src/theme/app_theme.dart';
import 'package:envelo/src/updates/automatic_checks.dart';
import 'package:envelo/src/updates/update_controller.dart';
import 'package:envelo/src/updates/update_service.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'helpers.dart';
import 'updates/fakes.dart';

/// Records the addresses opened, and answers [opens].
class FakeLinkOpener implements LinkOpener {
  FakeLinkOpener({this.opens = true});

  bool opens;
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return opens;
  }
}

/// Records the backups saved, and answers [result]: saved, cancelled
/// (false) or an error.
class FakeBackupSaver {
  Object result = true;
  final names = <String>[];

  Future<bool> call({
    required String title,
    required String fileName,
    required Uint8List bytes,
  }) async {
    names.add(fileName);
    final answer = result;
    if (answer is bool) return answer;
    throw answer;
  }
}

/// A phone tall enough for Settings and the pages to show every row.
void setTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 6000);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
}

Future<void> openPage(WidgetTester tester, String settings, String row) async {
  await openSettingsFromHome(tester, settings);
  await tester.scrollUntilVisible(
    find.text(row),
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tapVisible(tester, find.text(row));
}

/// Settings → Data and backup → Reset everything, in English.
Future<void> openReset(WidgetTester tester) async {
  await openPage(tester, 'Settings', 'Data and backup');
  await tapVisible(tester, find.text('Reset everything'));
}

/// The action [label] of the dialog shown.
Finder action(String label) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(label));

Future<void> tapAction(WidgetTester tester, String label) async {
  await tester.tap(action(label));
  await settle(tester);
}

const resetBodyEnd = 'Export a backup first if you may want it back.';
const resetBodyEndFr =
    'Exportez d’abord une sauvegarde si vous voulez pouvoir le récupérer.';

void main() {
  late FakeLinkOpener links;
  late FakeBackupSaver saver;

  setUp(() {
    links = FakeLinkOpener();
    saver = FakeBackupSaver();
  });

  List<Override> overrides({String version = '0.6.0'}) => [
    linkOpenerProvider.overrideWithValue(links),
    saveBackupFileProvider.overrideWithValue(saver.call),
    currentVersionProvider.overrideWithValue(version),
  ];

  Future<TestApp> pumpEnglish(WidgetTester tester, {String? version}) {
    setTallScreen(tester);
    return pumpApp(
      tester,
      plan: samplePlan(),
      locale: 'en',
      overrides: overrides(version: version ?? '0.6.0'),
    );
  }

  Future<bool> hasBudget(WidgetTester tester, TestApp app) async =>
      await tester.runAsync(app.repository.loadSnapshot) != null;

  group('Settings', () {
    testWidgets('AC1: the groups and rows of R1, in that order', (
      tester,
    ) async {
      await pumpEnglish(tester);
      await openSettingsFromHome(tester, 'Settings');

      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      final order = [
        'APPEARANCE',
        'Language',
        'Notifications',
        'BUDGET',
        'Budget period start',
        'Currency',
        'DATA',
        'Data and backup',
        'ENVELO',
        'Support',
        'About',
      ];
      for (final (i, text) in order.indexed.skip(1)) {
        expect(top(text), greaterThan(top(order[i - 1])), reason: text);
      }
      expect(find.text('Import, backups, reset'), findsOneWidget);
      expect(
        find.text('User guide, report a bug, suggest a feature'),
        findsOneWidget,
      );
      expect(find.text('Version 0.6.0'), findsOneWidget);

      // Moved off Settings.
      for (final gone in [
        'Import',
        'Export a backup',
        'Restore a backup',
        'What Envelo does',
        'Free software under the GNU GPL v3 license',
      ]) {
        expect(find.text(gone), findsNothing, reason: gone);
      }
    });

    testWidgets('R2: each page has a back button returning to Settings', (
      tester,
    ) async {
      await pumpEnglish(tester);
      await openSettingsFromHome(tester, 'Settings');
      for (final (row, title) in [
        ('Data and backup', 'Data and backup'),
        ('Support', 'Support'),
        ('About', 'About'),
      ]) {
        await tapVisible(tester, find.text(row));
        expect(find.text(title), findsWidgets);
        await tester.tap(find.byTooltip('Back'));
        await settle(tester);
        expect(find.text('APPEARANCE'), findsOneWidget, reason: row);
      }
    });
  });

  group('Data and backup', () {
    testWidgets('AC2: IMPORT, BACKUP, and Reset everything alone at the '
        'bottom, in the error colour, no chevron', (tester) async {
      await pumpEnglish(tester);
      await openPage(tester, 'Settings', 'Data and backup');

      double top(Finder finder) => tester.getTopLeft(finder).dy;
      final order = [
        find.text('IMPORT'),
        find.text('Import'),
        find.text('BACKUP'),
        find.text('Export a backup'),
        find.text('Restore a backup'),
        find.text('Reset everything'),
      ];
      for (final (i, finder) in order.indexed.skip(1)) {
        expect(top(finder), greaterThan(top(order[i - 1])));
      }
      expect(find.text('Set up your budget from your bank'), findsOneWidget);
      expect(
        find.text('Erase the budget and settings on this phone'),
        findsOneWidget,
      );
      final reset = find.widgetWithText(ListTile, 'Reset everything');
      expect(tester.widget<ListTile>(reset).trailing, isNull);
      // The overspent red of spec 0002.
      final overspent = Theme.of(tester.element(reset))
          .extension<BudgetColors>()!
          .overspent;
      expect(
        tester.widget<Text>(find.text('Reset everything')).style?.color,
        overspent,
      );
    });

    testWidgets('AC2: Import opens as before; its back returns here', (
      tester,
    ) async {
      await pumpEnglish(tester);
      await openPage(tester, 'Settings', 'Data and backup');
      await tapVisible(tester, find.text('Import'));
      expect(find.text('From a bank export'), findsOneWidget);
      await tester.pageBack();
      await settle(tester);
      expect(find.text('Reset everything'), findsOneWidget);
    });

    testWidgets('AC2: Export a backup saves envelo-backup-<date>.json', (
      tester,
    ) async {
      await pumpEnglish(tester);
      await openPage(tester, 'Settings', 'Data and backup');
      await tapVisible(tester, find.text('Export a backup'));
      expect(saver.names, ['envelo-backup-2026-12-07.json']);
      expect(find.text('Backup saved'), findsOneWidget);
    });
  });

  group('Reset everything', () {
    testWidgets('AC3: the first dialog says what is erased, with three '
        'actions', (tester) async {
      await pumpEnglish(tester);
      await openReset(tester);
      expect(find.text('Erase everything?'), findsOneWidget);
      expect(find.textContaining('Envelo erases your budget'), findsOneWidget);
      expect(find.textContaining(resetBodyEnd), findsOneWidget);
      for (final label in ['Cancel', 'Export a backup first', 'Continue']) {
        expect(action(label), findsOneWidget);
      }
    });

    for (final (name, Object result, message) in [
      ('saved', true, 'Backup saved'),
      ('cancelled', false, null),
      ('failed', const FileSystemException('full'), 'Could not save'),
    ]) {
      testWidgets('AC3, R6: Export a backup first runs the export, then the '
          'dialog again ($name)', (tester) async {
        final app = await pumpEnglish(tester);
        saver.result = result;
        await openReset(tester);
        await tapAction(tester, 'Export a backup first');

        expect(saver.names, ['envelo-backup-2026-12-07.json']);
        if (message != null) {
          expect(find.textContaining(message), findsOneWidget);
        }
        expect(find.text('Erase everything?'), findsOneWidget);
        await tapAction(tester, 'Cancel');
        expect(find.text('Erase everything?'), findsNothing);
        expect(await hasBudget(tester, app), isTrue);
      });
    }

    testWidgets('AC4: Continue opens the second dialog; Cancel erases '
        'nothing', (tester) async {
      final app = await pumpEnglish(tester);
      await openReset(tester);
      await tapAction(tester, 'Continue');
      expect(find.text('Erase everything?'), findsNothing);
      expect(find.text('Erase everything for good?'), findsOneWidget);
      expect(
        find.text(
          'There is no undo. Backup files you exported are not touched.',
        ),
        findsOneWidget,
      );
      expect(find.widgetWithText(FilledButton, 'Erase everything'), findsOne);
      expect(find.byType(TextField), findsNothing); // Nothing to type.

      await tapAction(tester, 'Cancel');
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Reset everything'), findsOneWidget);
      expect(await hasBudget(tester, app), isTrue);
    });

    testWidgets('AC4: Back or a tap outside, in either dialog, erases '
        'nothing', (tester) async {
      final app = await pumpEnglish(tester);
      Future<void> outside() async {
        await tester.tapAt(const Offset(5, 5));
        await settle(tester);
      }

      Future<void> back() async {
        await tester.binding.handlePopRoute();
        await settle(tester);
      }

      await openReset(tester);
      await back();
      expect(find.byType(AlertDialog), findsNothing);
      await tapVisible(tester, find.text('Reset everything'));
      await outside();
      expect(find.byType(AlertDialog), findsNothing);

      for (final close in [back, outside]) {
        await tapVisible(tester, find.text('Reset everything'));
        await tapAction(tester, 'Continue');
        await close();
        expect(find.byType(AlertDialog), findsNothing);
      }
      expect(await hasBudget(tester, app), isTrue);
      expect(app.notifications.cancelAlls, 0);
    });

    testWidgets('AC6: the first example: everything erased, the intro in '
        'the phone language, no way back to Settings', (tester) async {
      setTallScreen(tester);
      // Alex's trial: dark theme, English on a French phone, notifications
      // on, the Reports range and the import's mappings remembered.
      final app = await pumpApp(
        tester,
        plan: SetupPlan(
          currency: Currency.eur,
          periodStartDay: 1,
          defaultEnvelopeName: 'Misc',
          members: [
            MemberDraft(
              name: 'Alex',
              incomes: [IncomeDraft(label: 'Salary', amount: eur(2400))],
            ),
          ],
          envelopes: [
            EnvelopeDraft(name: 'Rent', allocation: eur(850)),
            EnvelopeDraft(name: 'Streaming', allocation: eur(20)),
          ],
          recurringRules: [
            RecurringRuleDraft(
              name: 'Netflix',
              envelopeName: 'Streaming',
              frequency: RecurrenceFrequency.monthly,
              dayOfMonth: 4,
              prices: [Effective(d('2026-01-01'), eur(13.49))],
            ),
            RecurringRuleDraft(
              name: 'Rent',
              envelopeName: 'Rent',
              frequency: RecurrenceFrequency.monthly,
              dayOfMonth: 1,
              prices: [Effective(d('2026-01-01'), eur(850))],
            ),
          ],
        ),
        seed: (repository) async {
          final snapshot = (await repository.loadSnapshot())!;
          final rent = snapshot.data.envelopes.firstWhere(
            (e) => e.name == 'Rent',
          );
          await repository.savePayeeRule('LANDLORD SCI', rent.id);
        },
        locale: 'fr',
        preferences: {
          'settings.locale': 'en',
          'settings.themeMode': 'dark',
          'notifications.enabled': true,
          'reports.periods': 12,
          'finishSetup.closed': true,
          'import.csvMappings': '{}',
        },
        overrides: overrides(),
      );
      expect(app.notifications.scheduled, isNotEmpty);
      app.notifications.shown.add(
        const NotificationMessage(
          id: 7,
          channel: NotificationChannel.envelopes,
          title: 'Streaming is nearly used up',
          payload: '/envelopes',
        ),
      );

      await openReset(tester);
      await tapAction(tester, 'Continue');
      await tapAction(tester, 'Erase everything');

      // R8: the budget, every preference, the notifications.
      expect(await hasBudget(tester, app), isFalse);
      final counts = await tester.runAsync(
        () async => {
          for (final table in app.database.allTables)
            table.actualTableName:
                (await app.database.select(table).get()).length,
        },
      );
      expect(counts!.values.toSet(), {0});
      expect(app.preferences.getKeys(), isEmpty);
      expect(app.notifications.cancelAlls, 1);
      expect(app.notifications.scheduled, isEmpty);
      expect(app.notifications.shown, isEmpty);

      // R11: the first launch, in the phone's language and the system theme.
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(IntroScreen), findsOneWidget);
      expect(find.text('Chaque montant a sa place'), findsOneWidget);
      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, ThemeMode.system);
      expect(materialApp.locale, isNull);
      final router = GoRouter.of(tester.element(find.byType(IntroScreen)));
      expect(router.canPop(), isFalse);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(IntroScreen), findsOneWidget);
      expect(find.text('Settings'), findsNothing);
      expect(find.text('Réglages'), findsNothing);

      // Notifications stay off for the new budget.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(EnveloApp)),
      );
      expect(container.read(introSeenProvider), isFalse);
    });

    testWidgets('AC7: if the budget cannot be erased, nothing changes and '
        'the message shows', (tester) async {
      setTallScreen(tester);
      final app = await pumpApp(
        tester,
        plan: samplePlan(),
        seed: (repository) async {
          final snapshot = (await repository.loadSnapshot())!;
          await repository.savePayeeRule(
            'LANDLORD SCI',
            snapshot.data.envelopes.first.id,
          );
        },
        locale: 'en',
        preferences: {
          'settings.themeMode': 'dark',
          'notifications.enabled': true,
        },
        overrides: overrides(),
      );
      // The last table refuses, after the others were emptied in the same
      // transaction.
      await tester.runAsync(
        () => app.database.customStatement(
          'CREATE TRIGGER refuse_erase BEFORE DELETE ON payee_rules '
          "BEGIN SELECT RAISE(ABORT, 'disk full'); END",
        ),
      );
      final keys = {
        for (final key in app.preferences.getKeys())
          key: app.preferences.get(key),
      };

      await openReset(tester);
      await tapAction(tester, 'Continue');
      await tapAction(tester, 'Erase everything');

      expect(find.textContaining('Could not erase: '), findsOneWidget);
      expect(find.textContaining('disk full'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Reset everything'), findsOneWidget);
      final snapshot = await tester.runAsync(app.repository.loadSnapshot);
      expect(snapshot!.payeeRules, hasLength(1));
      expect(snapshot.data.envelopes, hasLength(4));
      expect({
        for (final key in app.preferences.getKeys())
          key: app.preferences.get(key),
      }, keys);
      // The notifications come back as they were.
      expect(app.notifications.scheduled, isNotEmpty);
    });

    testWidgets('R8: a downloaded update is deleted', (tester) async {
      setTallScreen(tester);
      final updates = Directory.systemTemp.createTempSync('envelo_reset');
      addTearDown(() => updates.deleteSync(recursive: true));
      File('${updates.path}/envelo-0.7.0-arm64-v8a.apk').writeAsStringSync('x');
      final now = DateTime(2026, 12, 7, 9);
      final app = await pumpApp(
        tester,
        plan: samplePlan(),
        locale: 'en',
        // Checked a moment ago: no check at start.
        preferences: {'updates.lastCheck': now.millisecondsSinceEpoch},
        overrides: [
          ...overrides(),
          updaterEnabledProvider.overrideWithValue(true),
          updateClockProvider.overrideWithValue(() => now),
          updatePlatformProvider.overrideWithValue(
            FakeUpdatePlatform(directory: updates),
          ),
          updateServiceProvider.overrideWithValue(
            UpdateService(fakeGithub(releaseJson('0.7.0'))),
          ),
        ],
      );

      await openReset(tester);
      await tapAction(tester, 'Continue');
      await tapAction(tester, 'Erase everything');
      await settle(tester);

      expect(await hasBudget(tester, app), isFalse);
      expect(updates.listSync(), isEmpty);
      expect(app.preferences.getKeys(), isEmpty);
    });

    testWidgets('spec 0020, AC7: the update question comes back', (
      tester,
    ) async {
      setTallScreen(tester);
      final updates = Directory.systemTemp.createTempSync('envelo_reset');
      addTearDown(() => updates.deleteSync(recursive: true));
      final app = await pumpApp(
        tester,
        plan: samplePlan(),
        locale: 'en',
        preferences: {AutomaticUpdateChecksController.key: true},
        overrides: [
          ...overrides(),
          updaterEnabledProvider.overrideWithValue(true),
          updatePlatformProvider.overrideWithValue(
            FakeUpdatePlatform(directory: updates),
          ),
          updateServiceProvider.overrideWithValue(
            UpdateService(fakeGithub(releaseJson('0.1.0'))),
          ),
        ],
      );

      await openReset(tester);
      await tapAction(tester, 'Continue');
      await tapAction(tester, 'Erase everything');
      expect(
        app.preferences.containsKey(AutomaticUpdateChecksController.key),
        isFalse,
      );

      for (var i = 0; i < 3; i++) {
        await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
      }
      expect(
        find.textContaining('Look for new versions once a day?'),
        findsOneWidget,
      );
      expect(find.widgetWithText(FilledButton, 'Turn on'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Not now'), findsOneWidget);
    });

    testWidgets('AC12: the dialogs fit at 200 % text size', (tester) async {
      setLargeScreen(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      await pumpApp(tester, plan: samplePlan(), overrides: overrides());
      await openPage(tester, 'Réglages', 'Données et sauvegarde');
      await tester.scrollUntilVisible(
        find.text('Tout réinitialiser'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tapVisible(tester, find.text('Tout réinitialiser'));
      expect(find.textContaining(resetBodyEndFr), findsOneWidget);
      await tapAction(tester, 'Continuer');
      expect(find.text('Tout effacer définitivement ?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Support', () {
    testWidgets('AC8: four rows and the footer', (tester) async {
      await pumpEnglish(tester);
      await openPage(tester, 'Settings', 'Support');
      for (final (title, hint) in [
        ('User guide', 'How each screen works'),
        ('Report a bug', 'On GitHub, with the app version filled in'),
        ('Suggest a feature', 'On GitHub: describe your situation first'),
        ('Star Envelo on GitHub', 'It helps other people find it'),
      ]) {
        final row = find.widgetWithText(ListTile, title);
        expect(row, findsOneWidget);
        expect(
          find.descendant(of: row, matching: find.text(hint)),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: row,
            matching: find.byIcon(Icons.open_in_new_rounded),
          ),
          findsOneWidget,
        );
      }
      expect(
        find.text(
          'These links open GitHub in your browser or the GitHub app. '
          'Envelo itself sends nothing. Issues are public: never write your '
          'real amounts.',
        ),
        findsOneWidget,
      );
      // R15: nothing opens by itself.
      expect(links.opened, isEmpty);
    });

    testWidgets('AC8, R13: Report a bug opens the form with the version', (
      tester,
    ) async {
      await pumpEnglish(tester);
      await openPage(tester, 'Settings', 'Support');
      await tapVisible(tester, find.text('Report a bug'));
      expect(links.opened.map((u) => u.toString()), [
        'https://github.com/FlorianRuen/Envelo/issues/new'
            '?template=bug_report.yml&version=0.6.0',
      ]);
    });

    testWidgets('AC8: the other rows', (tester) async {
      await pumpEnglish(tester);
      await openPage(tester, 'Settings', 'Support');
      for (final row in [
        'User guide',
        'Suggest a feature',
        'Star Envelo on GitHub',
      ]) {
        await tapVisible(tester, find.text(row));
      }
      expect(links.opened.map((u) => u.toString()), [
        'https://github.com/FlorianRuen/Envelo/blob/v0.6.0/docs/USER_GUIDE.md',
        'https://github.com/FlorianRuen/Envelo/issues/new'
            '?template=feature_request.yml',
        'https://github.com/FlorianRuen/Envelo',
      ]);
    });

    testWidgets('AC8: the user guide follows the app language', (tester) async {
      setTallScreen(tester);
      await pumpApp(tester, plan: samplePlan(), overrides: overrides());
      await openPage(tester, 'Réglages', 'Support');
      await tapVisible(tester, find.text('Guide d’utilisation'));
      expect(
        links.opened.single.toString(),
        'https://github.com/FlorianRuen/Envelo/blob/v0.6.0/docs/'
        'USER_GUIDE.fr.md',
      );
    });

    testWidgets('a development build sends dev, and the guide of main', (
      tester,
    ) async {
      await pumpEnglish(tester, version: 'dev');
      await openPage(tester, 'Settings', 'Support');
      await tapVisible(tester, find.text('Report a bug'));
      await tapVisible(tester, find.text('User guide'));
      expect(links.opened.map((u) => u.toString()), [
        'https://github.com/FlorianRuen/Envelo/issues/new'
            '?template=bug_report.yml&version=dev',
        'https://github.com/FlorianRuen/Envelo/blob/main/docs/USER_GUIDE.md',
      ]);
    });

    testWidgets('AC9, R14: no app for the link: Copy link copies it', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      links.opens = false;
      await pumpEnglish(tester);
      await openPage(tester, 'Settings', 'Support');
      await tapVisible(tester, find.text('Star Envelo on GitHub'));

      expect(
        find.text('No app on this phone can open this link.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(SnackBarAction, 'Copy link'));
      await settle(tester);
      expect(copied, 'https://github.com/FlorianRuen/Envelo');
      expect(find.text('Link copied'), findsOneWidget);
    });
  });

  group('About', () {
    testWidgets('AC10: the header, the four points, Source code and the '
        'license', (tester) async {
      await pumpEnglish(tester);
      await openPage(tester, 'Settings', 'About');
      expect(find.text('About'), findsOneWidget);
      expect(find.text('Envelo'), findsOneWidget);
      expect(find.text('Version 0.6.0'), findsOneWidget);
      expect(find.text('WHAT ENVELO DOES'), findsOneWidget);
      for (final title in [
        'Every amount has its place',
        'Enter it once',
        'Yours alone',
        'Free and up to date',
      ]) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      expect(
        find.text('Free software under the GNU GPL v3 license'),
        findsOneWidget,
      );
      await tapVisible(tester, find.text('Source code on GitHub'));
      expect(links.opened.single.toString(), EnveloLinks.repository);
    });

    testWidgets('AC10: the page of "What Envelo does" is gone', (tester) async {
      await pumpEnglish(tester);
      GoRouter.of(tester.element(find.byType(Navigator).first))
          .go('/settings/features');
      await settle(tester);
      expect(find.text('Every amount has its place'), findsNothing);
    });
  });

  group('links', () {
    test('AC9: every link opens in another app', () async {
      final modes = <LaunchMode>[];
      final opener = UrlLauncherLinkOpener(
        launch:
            (
              url, {
              mode = LaunchMode.platformDefault,
              webViewConfiguration = const WebViewConfiguration(),
              browserConfiguration = const BrowserConfiguration(),
              webOnlyWindowName,
            }) async {
              modes.add(mode);
              return true;
            },
      );
      expect(await opener.open(EnveloLinks.repositoryPage), isTrue);
      expect(modes, [LaunchMode.externalApplication]);
    });

    test('R14: an error is a link that did not open', () async {
      final opener = UrlLauncherLinkOpener(
        launch: (
          url, {
          mode = LaunchMode.platformDefault,
          webViewConfiguration = const WebViewConfiguration(),
          browserConfiguration = const BrowserConfiguration(),
          webOnlyWindowName,
        }) async => throw PlatformException(code: 'ACTIVITY_NOT_FOUND'),
      );
      expect(await opener.open(EnveloLinks.repositoryPage), isFalse);
    });

    test('AC11: every link points to the project and carries only the '
        'version', () {
      final all = [
        EnveloLinks.repositoryPage,
        EnveloLinks.featureRequest,
        EnveloLinks.bugReport('0.6.0'),
        EnveloLinks.userGuide('0.6.0', 'en'),
        EnveloLinks.userGuide('0.6.0', 'fr'),
      ];
      for (final uri in all) {
        expect(uri.scheme, 'https');
        expect(uri.host, 'github.com');
        expect(uri.path, startsWith('/FlorianRuen/Envelo'));
        expect(
          uri.queryParameters.keys.toSet().difference({'template', 'version'}),
          isEmpty,
        );
      }
    });
  });
}
