import 'dart:convert';

import 'package:envelo/src/updates/automatic_checks.dart';
import 'package:envelo/src/updates/update_controller.dart';
import 'package:envelo/src/updates/update_service.dart';
import 'package:envelo/src/updates/update_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../helpers.dart';
import 'fakes.dart';

Future<void> pumpUpdaterApp(
  WidgetTester tester, {
  required http.Client client,
  bool enabled = true,
  String locale = 'en',
}) async {
  setLargeScreen(tester);
  await pumpApp(
    tester,
    plan: samplePlan(),
    locale: locale,
    // Automatic checks on (spec 0020): the startup check runs.
    preferences: {AutomaticUpdateChecksController.key: true},
    overrides: [
      updaterEnabledProvider.overrideWithValue(enabled),
      currentVersionProvider.overrideWithValue('0.2.0'),
      updatePlatformProvider.overrideWithValue(FakeUpdatePlatform()),
      updateServiceProvider.overrideWithValue(UpdateService(client)),
    ],
  );
}

Future<void> openSettings(
  WidgetTester tester, {
  String tooltip = 'Settings',
}) async {
  await tester.tap(find.byTooltip(tooltip));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(find.byType(UpdateTile).hitTestable(), 100);
}

void main() {
  testWidgets('offers a new version at startup, and in Settings', (
    tester,
  ) async {
    await pumpUpdaterApp(tester, client: fakeGithub(releaseJson('0.3.0')));
    expect(find.text('Envelo 0.3.0 is available.'), findsOneWidget);
    expect(find.widgetWithText(SnackBarAction, 'Update'), findsOneWidget);

    await openSettings(tester);
    expect(find.text('Version 0.3.0 is available'), findsOneWidget);
    expect(find.text('What’s new'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Update'), findsOneWidget);

    // The prompt goes away on its own.
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(find.text('Envelo 0.3.0 is available.'), findsNothing);
  });

  group('What’s new (spec 0007)', () {
    const notes =
        'Envelo 0.4.0: import your bank statement\n\n'
        '- Start from a bank export: amounts from **what you spent**.\n'
        '- Fix: refunds count again.\n\n'
        'Your budget does not change.\n\n'
        '---\n\n'
        'Envelo 0.4.0 : importez votre relevé bancaire\n\n'
        '- Partez d’un export bancaire : des montants d’après **vos dépenses**.\n'
        '- Correction : les remboursements comptent de nouveau.\n\n'
        'Votre budget ne change pas.\n\n'
        '---\n\n'
        '## Screens\n\n'
        '<img src="https://example.com/home.png" width="270" alt="home">';

    Finder rich(String text) => find.text(text, findRichText: true);

    Future<void> openWhatsNew(WidgetTester tester, String label) async {
      // The startup prompt would cover the button: let it go away first.
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.widgetWithText(TextButton, label));
    }

    void expectNoMarkdown(WidgetTester tester) {
      final texts = tester
          .widgetList<RichText>(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(RichText),
            ),
          )
          .map((t) => t.text.toPlainText())
          .join('\n');
      for (final symbol in ['#', '**', '- ', '---', '<img']) {
        expect(texts, isNot(contains(symbol)), reason: symbol);
      }
    }

    testWidgets('shows the English part, formatted (R11, AC7, AC8)', (
      tester,
    ) async {
      await pumpUpdaterApp(
        tester,
        client: fakeGithub(releaseJson('0.4.0', notes: notes)),
      );
      await openSettings(tester);
      // The tile previews the headline (R11).
      expect(find.text('Envelo 0.4.0: import your bank statement'), findsOne);

      await openWhatsNew(tester, 'What’s new');
      final dialog = find.byType(AlertDialog);
      expect(
        find.descendant(
          of: dialog,
          matching: rich('Envelo 0.4.0: import your bank statement'),
        ),
        findsOne,
      );
      expect(
        find.descendant(
          of: dialog,
          matching: rich(
            'Start from a bank export: amounts from what you '
            'spent.',
          ),
        ),
        findsOne,
      );
      expect(
        find.descendant(
          of: dialog,
          matching: rich(
            'Your budget does '
            'not change.',
          ),
        ),
        findsOne,
      );
      expect(find.textContaining('importez', findRichText: true), findsNothing);
      // One version after the installed one: no version heading.
      expect(find.text('Version 0.4.0'), findsNothing);
      expectNoMarkdown(tester);
    });

    testWidgets('shows only the French part in French', (tester) async {
      await pumpUpdaterApp(
        tester,
        client: fakeGithub(releaseJson('0.4.0', notes: notes)),
        locale: 'fr',
      );
      await openSettings(tester, tooltip: 'Réglages');
      expect(
        find.text('Envelo 0.4.0 : importez votre relevé bancaire'),
        findsOne,
      );
      await openWhatsNew(tester, 'Nouveautés');
      expect(
        rich('Correction : les remboursements comptent de nouveau.'),
        findsOne,
      );
      expect(
        find.textContaining('bank statement', findRichText: true),
        findsNothing,
      );
      expectNoMarkdown(tester);
    });

    testWidgets('lists every skipped version, newest first (R12, AC9)', (
      tester,
    ) async {
      await pumpUpdaterApp(
        tester,
        client: fakeGithub(
          releaseJson('0.4.0', notes: notes),
          older: [
            releaseJson('0.3.0'),
            releaseJson('0.2.0', notes: 'Installed: never shown'),
            releaseJson('0.1.0'),
          ],
        ),
      );
      await openSettings(tester);
      await openWhatsNew(tester, 'What’s new');
      final newest = tester.getTopLeft(find.text('Version 0.4.0'));
      final older = tester.getTopLeft(find.text('Version 0.3.0'));
      expect(newest.dy, lessThan(older.dy));
      expect(rich('Envelo 0.3.0: faster'), findsOne);
      // The installed version is not in the dialog (About's row, under it,
      // shows it).
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Version 0.2.0'),
        ),
        findsNothing,
      );
      expect(
        find.textContaining('never shown', findRichText: true),
        findsNothing,
      );
    });

    testWidgets('says when a version has no notes', (tester) async {
      await pumpUpdaterApp(
        tester,
        client: fakeGithub(releaseJson('0.4.0', notes: '')),
      );
      await openSettings(tester);
      await openWhatsNew(tester, 'What’s new');
      expect(find.text('No release notes for this version.'), findsOne);
    });
  });

  testWidgets('says when up to date, without a prompt', (tester) async {
    await pumpUpdaterApp(tester, client: fakeGithub(releaseJson('0.2.0')));
    expect(find.byType(SnackBar), findsNothing);
    await openSettings(tester);
    expect(find.text('Envelo is up to date'), findsOneWidget);
  });

  testWidgets('shows a readable error and retries', (tester) async {
    var online = false;
    await pumpUpdaterApp(
      tester,
      client: MockClient(
        (request) => online
            ? Future.value(
                http.Response.bytes(
                  utf8.encode(jsonEncode([releaseJson('0.2.0')])),
                  200,
                ),
              )
            : Future.error(http.ClientException('Failed host lookup')),
      ),
    );
    expect(find.byType(SnackBar), findsNothing);
    await openSettings(tester);
    expect(find.text('Could not check for updates'), findsOneWidget);
    expect(find.textContaining('Check your internet connection'), findsOne);

    online = true;
    await tapVisible(tester, find.text('Retry'));
    expect(find.text('Envelo is up to date'), findsOneWidget);
  });

  testWidgets('is hidden in builds without the updater', (tester) async {
    final requests = <Uri>[];
    await pumpUpdaterApp(
      tester,
      client: fakeGithub(releaseJson('0.3.0'), requests: requests),
      enabled: false,
    );
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Updates'), findsNothing);
    expect(requests, isEmpty);
  });
}
