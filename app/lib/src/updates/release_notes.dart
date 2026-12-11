import 'package:flutter/foundation.dart';

/// Reading the release notes shown under "What's new" (spec 0007, R11).
///
/// The release workflow publishes the notes as the English part, a `---`
/// line, the French part, and sometimes a third part with screenshots
/// (R8, R10). The app shows only the part in its language, formatted: the
/// headline, the bullets, `**bold**`. Anything else Markdown can hold is
/// shown as plain text, never as raw symbols.

/// The part of [notes] to show in [languageCode]: the second part for
/// French, the first one otherwise, and the whole text when the notes have
/// no `---` line (releases written in another shape).
String releaseNotesPart(String notes, String languageCode) {
  final parts = <List<String>>[[]];
  for (final line in notes.replaceAll('\r\n', '\n').split('\n')) {
    if (_rule.hasMatch(line)) {
      parts.add([]);
    } else {
      parts.last.add(line);
    }
  }
  String text(int index) => parts[index].join('\n').trim();
  if (parts.length == 1) return text(0);
  if (languageCode == 'fr' && text(1).isNotEmpty) return text(1);
  return text(0);
}

final _rule = RegExp(r'^\s*(-{3,}|\*{3,}|_{3,})\s*$');

enum ReleaseNotesBlockKind {
  /// The first line, "Envelo 0.4.0: import your bank statement".
  headline,

  /// A Markdown heading, shown as plain bold text.
  heading,
  bullet,
  paragraph,
}

/// A run of text, bold or not.
@immutable
class ReleaseNotesSpan {
  const ReleaseNotesSpan(this.text, {this.bold = false});

  final String text;
  final bool bold;

  @override
  bool operator ==(Object other) =>
      other is ReleaseNotesSpan && other.text == text && other.bold == bold;

  @override
  int get hashCode => Object.hash(text, bold);

  @override
  String toString() => bold ? '**$text**' : text;
}

@immutable
class ReleaseNotesBlock {
  const ReleaseNotesBlock(this.kind, this.spans);

  final ReleaseNotesBlockKind kind;
  final List<ReleaseNotesSpan> spans;

  /// The text without formatting.
  String get text => spans.map((s) => s.text).join();

  @override
  String toString() => '${kind.name}: ${spans.join()}';
}

/// The blocks of one language's part of the notes, in order.
List<ReleaseNotesBlock> parseReleaseNotes(String part) {
  final blocks = <ReleaseNotesBlock>[];
  final paragraph = <String>[];
  String? bullet;

  void flush() {
    if (bullet != null) {
      blocks.add(_block(ReleaseNotesBlockKind.bullet, bullet!));
      bullet = null;
    }
    if (paragraph.isNotEmpty) {
      final kind = blocks.isEmpty
          ? ReleaseNotesBlockKind.headline
          : ReleaseNotesBlockKind.paragraph;
      blocks.add(_block(kind, paragraph.join(' ')));
      paragraph.clear();
    }
  }

  for (final raw in part.replaceAll('\r\n', '\n').split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) {
      flush();
      continue;
    }
    final heading = RegExp(r'^#{1,6}\s+(.*?)\s*#*$').firstMatch(line);
    final item = RegExp(r'^[-*+]\s+(.*)$').firstMatch(line);
    if (heading != null) {
      flush();
      blocks.add(_block(ReleaseNotesBlockKind.heading, heading.group(1)!));
    } else if (item != null) {
      flush();
      bullet = item.group(1);
    } else if (bullet != null && raw.startsWith(' ')) {
      // A bullet written over several lines.
      bullet = '$bullet $line';
    } else {
      if (bullet != null) flush();
      paragraph.add(line);
    }
  }
  flush();
  return [
    for (final block in blocks)
      if (block.text.trim().isNotEmpty) block,
  ];
}

/// The line to preview the notes with: the headline in [languageCode], or
/// the first block when there is no headline. Empty for empty notes.
String releaseNotesHeadline(String notes, String languageCode) {
  final blocks = parseReleaseNotes(releaseNotesPart(notes, languageCode));
  return blocks.isEmpty ? '' : blocks.first.text;
}

ReleaseNotesBlock _block(ReleaseNotesBlockKind kind, String text) =>
    ReleaseNotesBlock(kind, _spans(_plain(text)));

/// Removes the Markdown and HTML that the notes may hold but the app does
/// not show: images, HTML tags, links (their text stays), code marks.
String _plain(String text) => text
    .replaceAll(RegExp(r'!\[[^\]]*\]\([^)]*\)'), '')
    .replaceAll(RegExp(r'<[^>]+>'), '')
    .replaceAllMapped(
      RegExp(r'\[([^\]]*)\]\([^)]*\)'),
      (match) => match.group(1)!,
    )
    .replaceAll('`', '')
    .replaceAll(RegExp(r'\s{2,}'), ' ')
    .trim();

/// Splits [text] on `**bold**` (or `__bold__`). An unmatched marker is
/// dropped rather than shown.
List<ReleaseNotesSpan> _spans(String text) {
  final spans = <ReleaseNotesSpan>[];
  final bold = RegExp(r'\*\*(.+?)\*\*|__(.+?)__');
  var start = 0;
  for (final match in bold.allMatches(text)) {
    if (match.start > start) {
      spans.add(ReleaseNotesSpan(_strip(text.substring(start, match.start))));
    }
    spans.add(
      ReleaseNotesSpan(_strip(match.group(1) ?? match.group(2)!), bold: true),
    );
    start = match.end;
  }
  if (start < text.length) {
    spans.add(ReleaseNotesSpan(_strip(text.substring(start))));
  }
  return [
    for (final span in spans)
      if (span.text.isNotEmpty) span,
  ];
}

String _strip(String text) => text.replaceAll('**', '').replaceAll('__', '');
