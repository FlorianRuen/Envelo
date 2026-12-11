/// The release notes of a version, built from `CHANGELOG.md` and
/// `CHANGELOG.fr.md` (spec 0007, R3, R8 to R10).
library;

/// One version's part of a changelog file.
final class ChangelogSection {
  const ChangelogSection({
    required this.headline,
    required this.bullets,
    required this.paragraph,
  });

  /// One line, such as "a logo, and a quicker start". Empty when missing.
  final String headline;

  /// The changes, one per bullet, without the leading "- ".
  final List<String> bullets;

  /// The optional text after the bullets, for people already using Envelo.
  /// Paragraphs are separated by a blank line. Empty when there is none.
  final String paragraph;
}

/// Why the notes of a version cannot be built (R9).
final class ReleaseNotesException implements Exception {
  const ReleaseNotesException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The section `## <version> (date)` of [changelog], or null when the file
/// has none.
ChangelogSection? readSection(String changelog, String version) {
  final lines = changelog.replaceAll('\r\n', '\n').split('\n');
  final heading = RegExp(
    '^## ${RegExp.escape(version)}(?:\\s+\\(.*\\))?\\s*\$',
  );
  final start = lines.indexWhere(heading.hasMatch);
  if (start < 0) return null;

  var headline = '';
  final bullets = <String>[];
  final paragraphs = <String>[];
  var current = <String>[];
  var inBullet = false;

  void endParagraph() {
    if (current.isNotEmpty) paragraphs.add(current.join(' '));
    current = <String>[];
  }

  for (final raw in lines.skip(start + 1)) {
    if (raw.startsWith('## ')) break;
    final line = raw.trimRight();
    if (line.trim().isEmpty) {
      inBullet = false;
      endParagraph();
      continue;
    }
    if (line.startsWith('- ')) {
      endParagraph();
      bullets.add(line.substring(2).trim());
      inBullet = true;
    } else if (inBullet && raw.startsWith(' ')) {
      // A bullet written over several lines.
      bullets[bullets.length - 1] += ' ${line.trim()}';
    } else if (bullets.isEmpty && headline.isEmpty && current.isEmpty) {
      headline = line.trim();
    } else {
      inBullet = false;
      current.add(line.trim());
    }
  }
  endParagraph();

  return ChangelogSection(
    headline: headline,
    bullets: bullets,
    paragraph: paragraphs.join('\n\n'),
  );
}

/// The notes published for [version] (R8): the English part, `---`, the
/// French part. Throws a [ReleaseNotesException] naming the file and what
/// is missing (R9).
String buildReleaseNotes({
  required String version,
  required String english,
  required String french,
}) {
  final en = _checked(english, version, 'CHANGELOG.md');
  final fr = _checked(french, version, 'CHANGELOG.fr.md');
  if (en.bullets.length != fr.bullets.length) {
    throw ReleaseNotesException(
      'CHANGELOG.md has ${en.bullets.length} bullets for $version and '
      'CHANGELOG.fr.md has ${fr.bullets.length}: they must say the same '
      'things.',
    );
  }
  return [
    _part('Envelo $version: ${en.headline}', en),
    '---',
    _part('Envelo $version : ${fr.headline}', fr),
  ].join('\n\n');
}

ChangelogSection _checked(String changelog, String version, String file) {
  final section = readSection(changelog, version);
  if (section == null) {
    throw ReleaseNotesException('$file has no section for $version.');
  }
  if (section.headline.isEmpty) {
    throw ReleaseNotesException(
      '$file: the section of $version has no headline (one line before '
      'the bullets).',
    );
  }
  if (section.bullets.isEmpty) {
    throw ReleaseNotesException(
      '$file: the section of $version has no bullet.',
    );
  }
  return section;
}

String _part(String title, ChangelogSection section) => [
  title,
  section.bullets.map((b) => '- $b').join('\n'),
  if (section.paragraph.isNotEmpty) section.paragraph,
].join('\n\n');

/// The "Screens" part of the notes (R10, spec 0001 R9), from the paths of
/// the screenshots added or changed since the previous tag, or null when
/// no English screenshot changed.
///
/// Each screen is shown once, in the light theme, or in the dark one when
/// only its dark image changed. Images are linked at [tag], so they never
/// change afterwards.
String? buildScreensPart({
  required Iterable<String> changedPaths,
  required String repository,
  required String tag,
}) {
  final pattern = RegExp(r'^docs/screenshots/en/(light|dark)/([^/]+)\.png$');
  final themes = <String, Set<String>>{};
  for (final path in changedPaths) {
    final match = pattern.firstMatch(path.trim());
    if (match == null) continue;
    themes.putIfAbsent(match.group(2)!, () => {}).add(match.group(1)!);
  }
  if (themes.isEmpty) return null;

  final screens = themes.keys.toList()..sort();
  final images = [
    for (final screen in screens)
      _image(
        repository,
        tag,
        screen,
        themes[screen]!.contains('light') ? 'light' : 'dark',
      ),
  ];
  return '---\n\n## Screens\n\n${images.join('\n')}';
}

String _image(String repository, String tag, String screen, String theme) =>
    '<img src="https://raw.githubusercontent.com/$repository/$tag/'
    'docs/screenshots/en/$theme/$screen.png" width="270" alt="$screen">';
