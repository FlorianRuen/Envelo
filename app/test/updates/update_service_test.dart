import 'dart:convert';
import 'dart:io';

import 'package:envelo/src/updates/github_release.dart';
import 'package:envelo/src/updates/release_version.dart';
import 'package:envelo/src/updates/update_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fakes.dart';

Matcher throwsUpdateError(UpdateErrorKind kind) =>
    throwsA(isA<UpdateException>().having((e) => e.kind, 'kind', kind));

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('envelo_updates_');
  });

  tearDown(() => directory.delete(recursive: true));

  group('fetchReleases', () {
    test('reads the stable releases, newest first, in one request', () async {
      final requests = <Uri>[];
      final service = UpdateService(
        MockClient((request) async {
          requests.add(request.url);
          return http.Response.bytes(
            utf8.encode(
              jsonEncode([
                releaseJson('0.2.0'),
                releaseJson('0.4.0-beta.1', prerelease: true),
                releaseJson('0.10.0'),
                releaseJson('0.3.1'),
              ]),
            ),
            200,
          );
        }),
      );
      final releases = await service.fetchReleases();
      expect(releases.map((r) => r.version), const [
        ReleaseVersion(0, 10, 0),
        ReleaseVersion(0, 3, 1),
        ReleaseVersion(0, 2, 0),
      ]);
      expect(requests.single, UpdateService.releasesUrl);
    });

    test('is empty when nothing is published yet', () async {
      expect(await UpdateService(fakeGithub(null)).fetchReleases(), isEmpty);
      final notFound = UpdateService(
        MockClient((_) async => http.Response('{}', 404)),
      );
      expect(await notFound.fetchReleases(), isEmpty);
    });

    test('reports rate limiting', () {
      final service = UpdateService(
        MockClient(
          (_) async => http.Response(
            '{"message": "API rate limit exceeded"}',
            403,
            headers: {'x-ratelimit-remaining': '0'},
          ),
        ),
      );
      expect(
        service.fetchReleases(),
        throwsUpdateError(UpdateErrorKind.rateLimited),
      );
    });

    test('reports other HTTP errors with their status', () {
      final service = UpdateService(
        MockClient((_) async => http.Response('Bad gateway', 502)),
      );
      expect(
        service.fetchReleases(),
        throwsA(
          isA<UpdateException>()
              .having((e) => e.kind, 'kind', UpdateErrorKind.server)
              .having((e) => e.statusCode, 'statusCode', 502),
        ),
      );
    });

    test('reports a broken answer', () {
      final service = UpdateService(
        MockClient((_) async => http.Response('<html>', 200)),
      );
      expect(
        service.fetchReleases(),
        throwsUpdateError(UpdateErrorKind.server),
      );
    });

    test('turns connection failures into network errors', () {
      for (final error in <Object>[
        http.ClientException('Failed host lookup'),
        const SocketException('Network is unreachable'),
      ]) {
        final service = UpdateService(MockClient((_) => Future.error(error)));
        expect(
          service.fetchReleases(),
          throwsUpdateError(UpdateErrorKind.network),
        );
      }
    });

    test('times out', () {
      final service = UpdateService(
        MockClient(
          (_) => Future.delayed(
            const Duration(seconds: 1),
            () => http.Response('', 200),
          ),
        ),
        timeout: const Duration(milliseconds: 10),
      );
      expect(
        service.fetchReleases(),
        throwsUpdateError(UpdateErrorKind.network),
      );
    });
  });

  group('fetchChecksums', () {
    test('reads SHA256SUMS', () async {
      final release = GithubRelease.fromJson(releaseJson('0.3.1'))!;
      final sums = await UpdateService(fakeGithub(releaseJson('0.3.1')))
          .fetchChecksums(release);
      expect(sums['envelo-0.3.1-arm64-v8a.apk'], apkSha256);
      expect(sums, hasLength(4));
    });

    test('fails when the release has no SHA256SUMS', () {
      final json = releaseJson('0.3.1', checksums: false);
      expect(
        UpdateService(fakeGithub(json))
            .fetchChecksums(GithubRelease.fromJson(json)!),
        throwsUpdateError(UpdateErrorKind.invalidRelease),
      );
    });
  });

  group('download', () {
    final release = GithubRelease.fromJson(releaseJson('0.3.1'))!;
    final asset = release.apkFor('arm64-v8a')!;

    test('saves a verified APK and reports progress', () async {
      final stale = File('${directory.path}/envelo-0.3.0-arm64-v8a.apk')
        ..writeAsStringSync('old');
      final progress = <(int, int?)>[];
      final apk = await UpdateService(fakeGithub(releaseJson('0.3.1')))
          .download(
            asset,
            expectedSha256: apkSha256.toUpperCase(),
            directory: directory,
            onProgress: (received, total) => progress.add((received, total)),
          );
      expect(apk.path, endsWith('/envelo-0.3.1-arm64-v8a.apk'));
      expect(apk.readAsBytesSync(), apkBytes);
      expect(progress.last, (apkBytes.length, apkBytes.length));
      expect(stale.existsSync(), isFalse, reason: 'old downloads are cleared');
    });

    test('rejects and deletes a file whose checksum does not match', () async {
      final service = UpdateService(fakeGithub(releaseJson('0.3.1')));
      await expectLater(
        service.download(asset, expectedSha256: 'f' * 64, directory: directory),
        throwsUpdateError(UpdateErrorKind.checksumMismatch),
      );
      expect(directory.listSync(), isEmpty);
    });

    test('reports HTTP errors', () async {
      final service = UpdateService(
        MockClient((_) async => http.Response('', 404)),
      );
      await expectLater(
        service.download(
          asset,
          expectedSha256: apkSha256,
          directory: directory,
        ),
        throwsUpdateError(UpdateErrorKind.server),
      );
    });

    test('reports a connection lost during the download', () async {
      final service = UpdateService(
        MockClient.streaming(
          (request, body) async => http.StreamedResponse(
            Stream.fromIterable([apkBytes.sublist(0, 4)])
                .followedBy(Stream.error(http.ClientException('Reset'))),
            200,
            contentLength: apkBytes.length,
          ),
        ),
      );
      await expectLater(
        service.download(
          asset,
          expectedSha256: apkSha256,
          directory: directory,
        ),
        throwsUpdateError(UpdateErrorKind.network),
      );
      expect(directory.listSync(), isEmpty, reason: 'partial file deleted');
    });
  });
}

extension<T> on Stream<T> {
  Stream<T> followedBy(Stream<T> next) async* {
    yield* this;
    yield* next;
  }
}
