// Prints the release notes of a version, built from the changelogs
// (spec 0007, R8 to R10). Run by the release workflow, from the root of
// the repository:
//
//   dart run tool/bin/release_notes.dart --version 0.4.0 --tag v0.4.0 \
//     --repository FlorianRuen/Envelo --screens changed-screenshots.txt
//
// --screens names a file listing the paths changed since the previous tag,
// one per line (git diff --name-only); without it, no "Screens" part.
// Exits with 1 and a message on stderr when the notes cannot be built.
import 'dart:io';

import 'package:envelo_tool/release_notes.dart';

void main(List<String> arguments) {
  final options = <String, String>{};
  for (var i = 0; i + 1 < arguments.length; i += 2) {
    options[arguments[i].replaceFirst(RegExp('^--'), '')] = arguments[i + 1];
  }
  final version = options['version'];
  if (version == null || arguments.length.isOdd) {
    stderr.writeln(
      'Usage: release_notes.dart --version X.Y.Z [--tag vX.Y.Z '
      '--repository owner/name --screens <file>] [--root <dir>]',
    );
    exit(64);
  }
  final root = options['root'] ?? '.';

  try {
    var notes = buildReleaseNotes(
      version: version,
      english: _read('$root/CHANGELOG.md'),
      french: _read('$root/CHANGELOG.fr.md'),
    );
    final screensFile = options['screens'];
    if (screensFile != null) {
      final screens = buildScreensPart(
        changedPaths: File(screensFile).readAsLinesSync(),
        repository: options['repository'] ?? 'FlorianRuen/Envelo',
        tag: options['tag'] ?? 'v$version',
      );
      if (screens != null) notes = '$notes\n\n$screens';
    }
    stdout.writeln(notes);
  } on ReleaseNotesException catch (e) {
    stderr.writeln(e.message);
    exit(1);
  }
}

String _read(String path) {
  final file = File(path);
  if (!file.existsSync()) throw ReleaseNotesException('$path is missing.');
  return file.readAsStringSync();
}
