import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import 'github_release.dart';

/// Why an update step failed. Each kind has its own message in the UI.
enum UpdateErrorKind {
  /// No connection, DNS failure, timeout…
  network,

  /// GitHub refuses unauthenticated calls for a while (60 per hour per IP).
  rateLimited,

  /// GitHub answered with an unexpected HTTP status.
  server,

  /// The release has no APK for this device, or no checksum for it.
  invalidRelease,

  /// The downloaded file does not match its SHA-256 and was deleted.
  checksumMismatch,

  /// The download could not be written to the device.
  storage,

  /// The system installer could not be opened.
  install,

  unknown,
}

class UpdateException implements Exception {
  const UpdateException(this.kind, {this.statusCode, this.cause});

  final UpdateErrorKind kind;

  /// HTTP status, for [UpdateErrorKind.server].
  final int? statusCode;
  final Object? cause;

  @override
  String toString() =>
      'UpdateException(${kind.name}'
      '${statusCode == null ? '' : ', HTTP $statusCode'}'
      '${cause == null ? '' : ', $cause'})';
}

/// Reads releases from GitHub and downloads them. Every failure is an
/// [UpdateException].
class UpdateService {
  UpdateService(this._client, {this.timeout = const Duration(seconds: 30)});

  final http.Client _client;

  /// For each request, and between two chunks of a download.
  final Duration timeout;

  /// The releases, newest first: one page of 30 holds the latest and the
  /// notes of the versions an update may skip (spec 0007, R12).
  static final releasesUrl = Uri.parse(
    'https://api.github.com/repos/FlorianRuen/Envelo/releases?per_page=30',
  );

  static const _headers = {
    'Accept': 'application/vnd.github+json',
    'X-GitHub-Api-Version': '2022-11-28',
    'User-Agent': 'Envelo-updater',
  };

  /// The stable releases, newest first; empty if none is published yet.
  Future<List<GithubRelease>> fetchReleases() async {
    final response = await _get(releasesUrl, headers: _headers);
    if (response.statusCode == 404) return const [];
    _checkStatus(response);
    try {
      return GithubRelease.listFromJson(
        jsonDecode(utf8.decode(response.bodyBytes)),
      );
    } on FormatException catch (e) {
      throw UpdateException(UpdateErrorKind.server, cause: e);
    }
  }

  /// The expected SHA-256 of every file of [release], from its `SHA256SUMS`.
  Future<Map<String, String>> fetchChecksums(GithubRelease release) async {
    final asset = release.checksums;
    if (asset == null) {
      throw const UpdateException(
        UpdateErrorKind.invalidRelease,
        cause: 'No SHA256SUMS',
      );
    }
    final response = await _get(asset.downloadUrl);
    _checkStatus(response);
    try {
      return parseSha256Sums(utf8.decode(response.bodyBytes));
    } on FormatException catch (e) {
      throw UpdateException(UpdateErrorKind.invalidRelease, cause: e);
    }
  }

  /// Downloads [asset] into [directory], replacing earlier downloads, and
  /// checks it against [expectedSha256]. A file that does not match is
  /// deleted and [UpdateErrorKind.checksumMismatch] is thrown.
  ///
  /// [onProgress] gets the bytes received so far and the total, if known.
  Future<File> download(
    ReleaseAsset asset, {
    required String expectedSha256,
    required Directory directory,
    void Function(int received, int? total)? onProgress,
  }) async {
    final target = File('${directory.path}/${asset.name}');
    final partial = File('${target.path}.part');
    await _storage(() => _clear(directory));

    final http.StreamedResponse response;
    try {
      response = await _client
          .send(http.Request('GET', asset.downloadUrl))
          .timeout(timeout);
    } on Object catch (e) {
      throw _networkError(e);
    }
    if (response.statusCode != 200) {
      unawaited(response.stream.drain<void>().catchError((Object _) {}));
      _checkStatus(
        http.Response('', response.statusCode, headers: response.headers),
      );
    }

    final total =
        response.contentLength ?? (asset.size > 0 ? asset.size : null);
    final digest = _DigestSink();
    final hasher = sha256.startChunkedConversion(digest);
    var received = 0;
    final sink = await _storage(() async => partial.openWrite());
    try {
      await sink.addStream(
        response.stream.timeout(timeout).map((chunk) {
          hasher.add(chunk);
          received += chunk.length;
          onProgress?.call(received, total);
          return chunk;
        }),
      );
      await sink.close();
    } on Object catch (e) {
      await _closeQuietly(sink);
      await _deleteQuietly(partial);
      throw e is FileSystemException
          ? UpdateException(UpdateErrorKind.storage, cause: e)
          : _networkError(e);
    }
    hasher.close();

    final actual = digest.value.toString();
    if (actual != expectedSha256.toLowerCase()) {
      await _deleteQuietly(partial);
      throw UpdateException(
        UpdateErrorKind.checksumMismatch,
        cause: 'expected $expectedSha256, got $actual',
      );
    }
    return _storage(() => partial.rename(target.path));
  }

  /// Deletes leftover downloads, for example once an update is installed.
  Future<void> clearDownloads(Directory directory) =>
      _storage(() => _clear(directory));

  Future<http.Response> _get(Uri url, {Map<String, String>? headers}) async {
    try {
      return await _client.get(url, headers: headers).timeout(timeout);
    } on Object catch (e) {
      throw _networkError(e);
    }
  }

  static void _checkStatus(http.Response response) {
    final status = response.statusCode;
    if (status == 200) return;
    final rateLimited =
        status == 429 ||
        (status == 403 && response.headers['x-ratelimit-remaining'] == '0');
    throw UpdateException(
      rateLimited ? UpdateErrorKind.rateLimited : UpdateErrorKind.server,
      statusCode: status,
    );
  }

  static UpdateException _networkError(Object error) => switch (error) {
    UpdateException() => error,
    http.ClientException() || IOException() || TimeoutException() =>
      UpdateException(UpdateErrorKind.network, cause: error),
    _ => UpdateException(UpdateErrorKind.unknown, cause: error),
  };

  static Future<T> _storage<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FileSystemException catch (e) {
      throw UpdateException(UpdateErrorKind.storage, cause: e);
    }
  }

  static Future<void> _clear(Directory directory) async {
    await directory.create(recursive: true);
    await for (final entity in directory.list()) {
      await entity.delete(recursive: true);
    }
  }

  static Future<void> _closeQuietly(IOSink sink) async {
    try {
      await sink.close();
    } on Object {
      // Already failed; the original error is reported.
    }
  }

  static Future<void> _deleteQuietly(File file) async {
    try {
      if (file.existsSync()) await file.delete();
    } on FileSystemException {
      // Left in the cache; the next download clears it.
    }
  }
}

class _DigestSink implements Sink<Digest> {
  late Digest value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
