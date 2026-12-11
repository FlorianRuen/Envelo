import 'package:envelo/src/updates/github_release.dart';
import 'package:envelo/src/updates/release_version.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  group('ReleaseVersion', () {
    test('parses tags and versions', () {
      expect(ReleaseVersion.tryParse('v1.2.3'), const ReleaseVersion(1, 2, 3));
      expect(ReleaseVersion.tryParse('0.10.0'), const ReleaseVersion(0, 10, 0));
      expect(
        ReleaseVersion.tryParse('1.2.3+45'),
        const ReleaseVersion(1, 2, 3),
      );
      expect('${ReleaseVersion.tryParse('v4.5.6')}', '4.5.6');
    });

    test('rejects prereleases, dev builds and junk', () {
      for (final text in [
        'dev',
        '',
        '1.2',
        '1.2.3.4',
        'v1.2.3-beta.1',
        '1.2.3-rc1',
        '01.2.3',
        'x1.2.3',
        '99999999999999999999.0.0',
      ]) {
        expect(ReleaseVersion.tryParse(text), isNull, reason: text);
      }
    });

    test('compares numerically, not as text', () {
      const v = ReleaseVersion.new;
      expect(v(0, 10, 0) > v(0, 9, 9), isTrue);
      expect(v(1, 0, 0) > v(0, 99, 99), isTrue);
      expect(v(0, 1, 10) > v(0, 1, 9), isTrue);
      expect(v(0, 1, 0) > v(0, 1, 0), isFalse);
      expect(v(0, 1, 0) > v(0, 2, 0), isFalse);
      expect(v(2, 0, 0).compareTo(v(2, 0, 0)), 0);
      expect([v(1, 0, 0), v(0, 2, 0), v(0, 10, 1)]..sort(), [
        v(0, 2, 0),
        v(0, 10, 1),
        v(1, 0, 0),
      ]);
    });
  });

  group('GithubRelease.fromJson', () {
    test('reads version, notes and assets', () {
      final release = GithubRelease.fromJson(releaseJson('0.2.0'))!;
      expect(release.version, const ReleaseVersion(0, 2, 0));
      expect(release.notes, startsWith('Envelo 0.2.0: faster'));
      expect(release.assets, hasLength(5));
      expect(release.checksums?.name, 'SHA256SUMS');
    });

    test('ignores prereleases, drafts and odd tags', () {
      expect(
        GithubRelease.fromJson(releaseJson('0.2.0', prerelease: true)),
        isNull,
      );
      expect(
        GithubRelease.fromJson({...releaseJson('0.2.0'), 'draft': true}),
        isNull,
      );
      expect(
        GithubRelease.fromJson({
          ...releaseJson('0.2.0'),
          'tag_name': 'nightly',
        }),
        isNull,
      );
    });

    test('throws on something that is not a release', () {
      expect(() => GithubRelease.fromJson([]), throwsFormatException);
      expect(
        () => GithubRelease.fromJson({'message': 'Bad credentials'}),
        throwsFormatException,
      );
    });
  });

  group('apkFor', () {
    final release = GithubRelease.fromJson(releaseJson('1.0.0'))!;

    test('picks the APK built for the primary ABI', () {
      expect(release.apkFor('arm64-v8a')?.name, 'envelo-1.0.0-arm64-v8a.apk');
      expect(
        release.apkFor('armeabi-v7a')?.name,
        'envelo-1.0.0-armeabi-v7a.apk',
      );
      expect(release.apkFor('x86_64')?.name, 'envelo-1.0.0-x86_64.apk');
    });

    test('falls back to the universal APK', () {
      expect(release.apkFor('x86')?.name, 'envelo-1.0.0-universal.apk');
      expect(release.apkFor('riscv64')?.name, 'envelo-1.0.0-universal.apk');
      expect(release.apkFor(null)?.name, 'envelo-1.0.0-universal.apk');
      final noArm64 = GithubRelease.fromJson(
        releaseJson('1.0.0', abis: ['armeabi-v7a', 'universal']),
      )!;
      expect(noArm64.apkFor('arm64-v8a')?.name, 'envelo-1.0.0-universal.apk');
    });

    test('is null when neither exists', () {
      final armOnly = GithubRelease.fromJson(
        releaseJson('1.0.0', abis: ['armeabi-v7a']),
      )!;
      expect(armOnly.apkFor('arm64-v8a'), isNull);
    });
  });

  group('parseSha256Sums', () {
    final a = 'a' * 64;
    final b = 'B' * 64;

    test('reads sha256sum output, text and binary mode', () {
      expect(
        parseSha256Sums(
          '$a  envelo-1.0.0-arm64-v8a.apk\n'
          '$b *envelo-1.0.0-universal.apk\r\n',
        ),
        {
          'envelo-1.0.0-arm64-v8a.apk': a,
          'envelo-1.0.0-universal.apk': 'b' * 64,
        },
      );
    });

    test('skips blank and malformed lines', () {
      expect(
        parseSha256Sums(
          '\n# comment\n'
          'abc  short.apk\n'
          '${'g' * 64}  not-hex.apk\n'
          '$a  ok.apk\n',
        ),
        {'ok.apk': a},
      );
    });
  });
}
