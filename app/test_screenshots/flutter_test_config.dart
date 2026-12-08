import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs before every test of this folder: loads the real fonts, otherwise
/// Flutter's test font draws every letter and icon as a box.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await _loadSdkFonts();
  await testMain();
}

/// Roboto (the Android font the theme asks for) and the Material icons,
/// both shipped with the Flutter SDK.
///
/// When the app bundles its own font (spec 0002), load it here too, from
/// the app's assets.
Future<void> _loadSdkFonts() async {
  final fonts = Directory(
    '${_flutterRoot()}/bin/cache/artifacts/material_fonts',
  );
  if (!fonts.existsSync()) {
    throw StateError('Flutter SDK fonts not found in ${fonts.path}');
  }
  Future<void> load(String family, Iterable<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = File('${fonts.path}/$file').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await load('Roboto', [
    for (final weight in ['Light', 'Regular', 'Medium', 'Bold', 'Black'])
      'Roboto-$weight.ttf',
  ]);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

/// The Flutter SDK running the tests: `FLUTTER_ROOT` when the flutter tool
/// sets it, otherwise found from the test runner, which lives in
/// `<sdk>/bin/cache/artifacts/engine/<platform>/flutter_tester`.
String _flutterRoot() {
  final fromEnvironment = Platform.environment['FLUTTER_ROOT'];
  if (fromEnvironment != null && fromEnvironment.isNotEmpty) {
    return fromEnvironment;
  }
  var directory = File(Platform.resolvedExecutable).parent;
  while (directory.parent.path != directory.path) {
    if (Directory('${directory.path}/bin/cache').existsSync()) {
      return directory.path;
    }
    directory = directory.parent;
  }
  throw StateError('Flutter SDK not found from ${Platform.resolvedExecutable}');
}
