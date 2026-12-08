import 'dart:convert';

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
}) async {
  setLargeScreen(tester);
  await pumpApp(
    tester,
    plan: samplePlan(),
    locale: 'en',
    overrides: [
      updaterEnabledProvider.overrideWithValue(enabled),
      currentVersionProvider.overrideWithValue('0.2.0'),
      updatePlatformProvider.overrideWithValue(FakeUpdatePlatform()),
      updateServiceProvider.overrideWithValue(UpdateService(client)),
    ],
  );
}

Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Settings'));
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
                  utf8.encode(jsonEncode(releaseJson('0.2.0'))),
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
