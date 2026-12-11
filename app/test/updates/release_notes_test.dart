import 'package:envelo/src/updates/release_notes.dart';
import 'package:flutter_test/flutter_test.dart';

/// Notes as the release workflow publishes them (spec 0007, R8, R10).
const _published = '''
Envelo 0.4.0: import your bank statement

- Start from a bank export: each envelope gets an amount from **what you
  spent**.
- Fix: refunds are taken off the period total again.

Already using Envelo? Your budget does not change.

---

Envelo 0.4.0 : importez votre relevé bancaire

- Partez d'un export bancaire : chaque enveloppe reçoit un montant d'après **vos dépenses**.
- Correction : les remboursements sont de nouveau déduits du total.

Vous utilisez déjà Envelo ? Votre budget ne change pas.

---

## Screens

<img src="https://raw.githubusercontent.com/FlorianRuen/Envelo/v0.4.0/docs/screenshots/en/light/home.png" width="270" alt="home">
''';

String _kinds(List<ReleaseNotesBlock> blocks) =>
    blocks.map((b) => b.kind.name).join(', ');

void main() {
  group('releaseNotesPart (R11)', () {
    test('takes the English part in English, the French one in French', () {
      expect(
        releaseNotesPart(_published, 'en'),
        startsWith('Envelo 0.4.0: import your bank statement'),
      );
      expect(
        releaseNotesPart(_published, 'en'),
        endsWith('Your budget does not change.'),
      );
      expect(
        releaseNotesPart(_published, 'fr'),
        startsWith('Envelo 0.4.0 : importez votre relevé bancaire'),
      );
      expect(
        releaseNotesPart(_published, 'fr'),
        endsWith('Votre budget ne change pas.'),
      );
    });

    test('never shows the Screens part', () {
      for (final language in ['en', 'fr', 'de']) {
        expect(releaseNotesPart(_published, language), isNot(contains('img')));
      }
    });

    test('falls back to English when there is no French part', () {
      const english = 'Envelo 0.1.0: first\n\n- One\n\n---\n\n';
      expect(releaseNotesPart(english, 'fr'), 'Envelo 0.1.0: first\n\n- One');
      expect(releaseNotesPart(_published, 'de'), startsWith('Envelo 0.4.0:'));
    });

    test('keeps notes without a rule whole', () {
      const old = '## What’s Changed\n* chore: bootstrap\n';
      expect(releaseNotesPart(old, 'fr'), old.trim());
    });
  });

  group('parseReleaseNotes (R11)', () {
    test('reads the headline, the bullets and the paragraph', () {
      final blocks = parseReleaseNotes(releaseNotesPart(_published, 'en'));
      expect(_kinds(blocks), 'headline, bullet, bullet, paragraph');
      expect(blocks[0].text, 'Envelo 0.4.0: import your bank statement');
      expect(
        blocks[1].text,
        'Start from a bank export: each envelope gets an amount from what '
        'you spent.',
      );
      expect(blocks[1].spans, const [
        ReleaseNotesSpan(
          'Start from a bank export: each envelope gets an '
          'amount from ',
        ),
        ReleaseNotesSpan('what you spent', bold: true),
        ReleaseNotesSpan('.'),
      ]);
      expect(
        blocks[3].text,
        'Already using Envelo? Your budget does not '
        'change.',
      );
    });

    test('shows no Markdown symbol (AC8)', () {
      const markdown = '''
## What’s Changed
* chore: bootstrap by @someone in https://github.com/x/pull/1
- see [the guide](https://example.com/guide) and `code`
![logo](https://example.com/logo.png)

**Full Changelog**: https://github.com/x/commits/v0.1.0
''';
      final blocks = parseReleaseNotes(markdown);
      expect(_kinds(blocks), 'heading, bullet, bullet, paragraph');
      final text = blocks.map((b) => b.text).join('\n');
      expect(text, isNot(contains('#')));
      expect(text, isNot(contains('**')));
      expect(text, isNot(contains('](')));
      expect(text, isNot(contains('`')));
      expect(blocks[0].text, 'What’s Changed');
      expect(blocks[2].text, 'see the guide and code');
      expect(
        blocks[3].spans.first,
        const ReleaseNotesSpan('Full Changelog', bold: true),
      );
    });

    test('is empty for empty notes', () {
      expect(parseReleaseNotes(''), isEmpty);
      expect(parseReleaseNotes('\n\n'), isEmpty);
    });
  });

  test('releaseNotesHeadline gives the line to preview', () {
    expect(
      releaseNotesHeadline(_published, 'fr'),
      'Envelo 0.4.0 : importez votre relevé bancaire',
    );
    expect(
      releaseNotesHeadline(_published, 'en'),
      'Envelo 0.4.0: import your bank statement',
    );
    expect(releaseNotesHeadline('- Only a bullet', 'en'), 'Only a bullet');
    expect(releaseNotesHeadline('', 'en'), isEmpty);
  });
}
