import 'package:envelo_tool/release_notes.dart';
import 'package:test/test.dart';

const _english = '''
# Changelog

Intro text, with a [link](CHANGELOG.fr.md).

## Unreleased

- Something not released yet.

## 0.4.0 (2026-12-20)

import your bank statement

- Start your budget from a bank export: each envelope gets an amount from
  what you spent.
- Fix: refunds are taken off the period total again.

Already using Envelo? Your budget does not change.

## 0.3.0 (2026-12-09)

a logo

- An icon.
''';

const _french = '''
# Nouveautés

## Pas encore publié

## 0.4.0 (2026-12-20)

importez votre relevé bancaire

- Démarrez votre budget depuis un export bancaire : chaque enveloppe reçoit un montant d'après vos dépenses.
- Correction : les remboursements sont de nouveau déduits du total de la période.

Vous utilisez déjà Envelo ? Votre budget ne change pas.

## 0.3.0 (2026-12-09)

un logo

- Une icône.
''';

void main() {
  group('readSection', () {
    test('reads the headline, the bullets and the paragraph', () {
      final section = readSection(_english, '0.4.0')!;
      expect(section.headline, 'import your bank statement');
      expect(section.bullets, [
        'Start your budget from a bank export: each envelope gets an amount '
            'from what you spent.',
        'Fix: refunds are taken off the period total again.',
      ]);
      expect(
        section.paragraph,
        'Already using Envelo? Your budget does not '
        'change.',
      );
    });

    test('stops at the next version', () {
      final section = readSection(_english, '0.3.0')!;
      expect(section.headline, 'a logo');
      expect(section.bullets, ['An icon.']);
      expect(section.paragraph, isEmpty);
    });

    test('is null for a version with no section', () {
      expect(readSection(_english, '0.4.1'), isNull);
      // "0.4.0" must not match "0.4.01" or "10.4.0".
      expect(
        readSection('## 10.4.0 (2026-01-01)\n\nx\n\n- y\n', '0.4.0'),
        isNull,
      );
    });

    test('reads Windows line endings', () {
      final section = readSection(_english.replaceAll('\n', '\r\n'), '0.4.0');
      expect(section!.bullets, hasLength(2));
    });
  });

  group('buildReleaseNotes (R8)', () {
    test('gives the English part, a rule, then the French part', () {
      expect(
        buildReleaseNotes(version: '0.4.0', english: _english, french: _french),
        'Envelo 0.4.0: import your bank statement\n'
        '\n'
        '- Start your budget from a bank export: each envelope gets an amount '
        'from what you spent.\n'
        '- Fix: refunds are taken off the period total again.\n'
        '\n'
        'Already using Envelo? Your budget does not change.\n'
        '\n'
        '---\n'
        '\n'
        'Envelo 0.4.0 : importez votre relevé bancaire\n'
        '\n'
        "- Démarrez votre budget depuis un export bancaire : chaque enveloppe "
        "reçoit un montant d'après vos dépenses.\n"
        '- Correction : les remboursements sont de nouveau déduits du total de '
        'la période.\n'
        '\n'
        'Vous utilisez déjà Envelo ? Votre budget ne change pas.',
      );
    });

    test('has no paragraph when the section has none', () {
      expect(
        buildReleaseNotes(version: '0.3.0', english: _english, french: _french),
        'Envelo 0.3.0: a logo\n\n- An icon.\n\n---\n\n'
        'Envelo 0.3.0 : un logo\n\n- Une icône.',
      );
    });
  });

  group('buildReleaseNotes refuses (R9)', () {
    Matcher fails(String message) => throwsA(
      isA<ReleaseNotesException>().having((e) => e.message, 'message', message),
    );

    test('a version with no section', () {
      expect(
        () => buildReleaseNotes(
          version: '0.4.1',
          english: _english,
          french: _french,
        ),
        fails('CHANGELOG.md has no section for 0.4.1.'),
      );
      expect(
        () => buildReleaseNotes(
          version: '0.4.0',
          english: _english,
          french: '## 0.3.0\n\nun logo\n\n- Une icône.\n',
        ),
        fails('CHANGELOG.fr.md has no section for 0.4.0.'),
      );
    });

    test('a section with no bullet', () {
      expect(
        () => buildReleaseNotes(
          version: '0.5.0',
          english: '## 0.5.0 (2027-01-01)\n\nheadline\n',
          french: _french,
        ),
        fails('CHANGELOG.md: the section of 0.5.0 has no bullet.'),
      );
    });

    test('a section with no headline', () {
      expect(
        () => buildReleaseNotes(
          version: '0.5.0',
          english: '## 0.5.0 (2027-01-01)\n\n- A change.\n',
          french: _french,
        ),
        fails(
          'CHANGELOG.md: the section of 0.5.0 has no headline (one line '
          'before the bullets).',
        ),
      );
    });

    test('different numbers of bullets', () {
      expect(
        () => buildReleaseNotes(
          version: '0.4.0',
          english: _english,
          french: '## 0.4.0\n\ntitre\n\n- Une seule puce.\n',
        ),
        fails(
          'CHANGELOG.md has 2 bullets for 0.4.0 and CHANGELOG.fr.md has 1: '
          'they must say the same things.',
        ),
      );
    });
  });

  group('buildScreensPart (R10)', () {
    String image(String theme, String screen) =>
        '<img src="https://raw.githubusercontent.com/FlorianRuen/Envelo/'
        'v0.4.0/docs/screenshots/en/$theme/$screen.png" width="270" '
        'alt="$screen">';

    test('shows each changed screen once, light first', () {
      expect(
        buildScreensPart(
          changedPaths: [
            'docs/screenshots/en/light/home.png',
            'docs/screenshots/en/dark/home.png',
            'docs/screenshots/fr/light/home.png',
            'docs/screenshots/en/dark/envelopes.png',
            'app/lib/main.dart',
          ],
          repository: 'FlorianRuen/Envelo',
          tag: 'v0.4.0',
        ),
        '---\n\n## Screens\n\n'
        '${image('dark', 'envelopes')}\n'
        '${image('light', 'home')}',
      );
    });

    test('is null when no English screenshot changed', () {
      expect(
        buildScreensPart(
          changedPaths: ['docs/screenshots/fr/light/home.png', 'README.md'],
          repository: 'FlorianRuen/Envelo',
          tag: 'v0.4.0',
        ),
        isNull,
      );
      expect(
        buildScreensPart(
          changedPaths: const [],
          repository: 'FlorianRuen/Envelo',
          tag: 'v0.4.0',
        ),
        isNull,
      );
    });
  });
}
