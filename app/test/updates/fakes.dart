import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:envelo/src/updates/update_platform.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Content of the fake APKs served by [fakeGithub].
final apkBytes = utf8.encode('not really an APK');
final apkSha256 = sha256.convert(apkBytes).toString();

const _downloads = 'https://github.com/FlorianRuen/Envelo/releases/download';

/// A release, as in the `releases` answer of the GitHub API.
Map<String, Object?> releaseJson(
  String version, {
  List<String> abis = const ['armeabi-v7a', 'arm64-v8a', 'x86_64', 'universal'],
  bool checksums = true,
  bool prerelease = false,
  String? notes,
}) => {
  'tag_name': 'v$version',
  'name': 'Envelo $version',
  'draft': false,
  'prerelease': prerelease,
  'body':
      notes ??
      'Envelo $version: faster\n\n- Faster\n\n---\n\n'
          'Envelo $version : plus rapide\n\n- Plus rapide',
  'assets': [
    for (final abi in abis)
      {
        'name': 'envelo-$version-$abi.apk',
        'size': apkBytes.length,
        'browser_download_url':
            '$_downloads/v$version/envelo-$version-$abi.apk',
      },
    if (checksums)
      {
        'name': 'SHA256SUMS',
        'size': 100,
        'browser_download_url': '$_downloads/v$version/SHA256SUMS',
      },
  ],
};

/// A fake GitHub serving [release] (and the [older] releases after it) and
/// its files; no release at all when [release] is `null`. APKs are served
/// as [apkBytes]; SHA256SUMS lists [sha] (default: the real digest) for each
/// APK of [release].
MockClient fakeGithub(
  Map<String, Object?>? release, {
  List<Map<String, Object?>> older = const [],
  String? sha,
  List<Uri>? requests,
}) => MockClient((request) async {
  requests?.add(request.url);
  final path = request.url.path;
  if (path.endsWith('/releases')) {
    return http.Response.bytes(
      utf8.encode(jsonEncode([?release, ...older])),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }
  if (path.endsWith('/SHA256SUMS')) {
    final assets = (release!['assets']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .map((asset) => asset['name']! as String)
        .where((name) => name.endsWith('.apk'));
    return http.Response(
      [for (final name in assets) '${sha ?? apkSha256}  $name'].join('\n'),
      200,
    );
  }
  if (path.endsWith('.apk')) return http.Response.bytes(apkBytes, 200);
  return http.Response('', 404);
});

class FakeUpdatePlatform implements UpdatePlatform {
  /// Without [directory], downloads fail (for widget tests, which must not
  /// touch the file system).
  FakeUpdatePlatform({
    this.directory,
    this.abi = 'arm64-v8a',
    this.canInstall = true,
  });

  final Directory? directory;
  final String? abi;
  bool canInstall;
  final installed = <String>[];
  var openedSettings = 0;

  @override
  Future<String?> primaryAbi() async => abi;

  @override
  Future<Directory> updatesDirectory() async =>
      directory ?? (throw const FileSystemException('No directory in tests'));

  @override
  Future<bool> canInstallPackages() async => canInstall;

  @override
  Future<void> openInstallSettings() async => openedSettings++;

  @override
  Future<void> installApk(File apk) async => installed.add(apk.path);
}
