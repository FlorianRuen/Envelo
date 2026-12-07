import 'package:envelo/src/app.dart';
import 'package:envelo/src/settings/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> pumpApp(
  WidgetTester tester, {
  Map<String, Object> preferences = const {},
}) async {
  SharedPreferences.setMockInitialValues(preferences);
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const EnveloApp(),
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}

void main() {
  testWidgets('starts on the home screen, in the saved language', (
    tester,
  ) async {
    await pumpApp(tester, preferences: {'settings.locale': 'fr'});
    expect(find.text('Accueil'), findsOneWidget);
    expect(find.text('Votre budget s’affichera ici'), findsOneWidget);
  });

  testWidgets('navigates between tabs', (tester) async {
    await pumpApp(tester, preferences: {'settings.locale': 'en'});
    await tester.tap(find.text('Envelopes'));
    await tester.pumpAndSettle();
    expect(find.text('No envelopes yet'), findsOneWidget);
  });

  testWidgets('switching to dark theme applies and is saved', (tester) async {
    final prefs = await pumpApp(tester, preferences: {'settings.locale': 'en'});
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(prefs.getString('settings.themeMode'), 'dark');
  });

  testWidgets('switching language updates the interface', (tester) async {
    await pumpApp(tester, preferences: {'settings.locale': 'en'});
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Français').last);
    await tester.pumpAndSettle();
    expect(find.text('Réglages'), findsWidgets);
  });
}
