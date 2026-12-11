import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'release_version.dart';

/// A file attached to a GitHub release.
@immutable
class ReleaseAsset {
  const ReleaseAsset({
    required this.name,
    required this.downloadUrl,
    required this.size,
  });

  final String name;
  final Uri downloadUrl;

  /// In bytes.
  final int size;
}

/// The parts of a GitHub release the updater needs.
@immutable
class GithubRelease {
  const GithubRelease({
    required this.version,
    required this.notes,
    required this.assets,
  });

  final ReleaseVersion version;

  /// Release notes, in Markdown: the English part, `---`, the French part
  /// (spec 0007, R8). See `release_notes.dart`.
  final String notes;
  final List<ReleaseAsset> assets;

  /// Reads a release from the GitHub REST API (an item of
  /// `GET /repos/{owner}/{repo}/releases`).
  ///
  /// Returns `null` for drafts, prereleases and tags that are not `vX.Y.Z`.
  /// Throws a [FormatException] if [json] is not a release.
  static GithubRelease? fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('Release: not a JSON object');
    }
    if (json case {'draft': true} || {'prerelease': true}) return null;
    final tag = json['tag_name'];
    final assets = json['assets'];
    if (tag is! String || assets is! List<Object?>) {
      throw const FormatException('Release: missing tag_name or assets');
    }
    final version = ReleaseVersion.tryParse(tag);
    if (version == null) return null;
    return GithubRelease(
      version: version,
      notes: switch (json['body']) {
        final String body => body.trim(),
        _ => '',
      },
      assets: [
        for (final asset in assets)
          if (asset case {
            'name': final String name,
            'browser_download_url': final String url,
          })
            ReleaseAsset(
              name: name,
              downloadUrl: Uri.parse(url),
              size: switch (asset['size']) {
                final int size => size,
                _ => 0,
              },
            ),
      ],
    );
  }

  /// Reads the list of releases (`GET /repos/{owner}/{repo}/releases`),
  /// keeping the stable `vX.Y.Z` ones, newest first.
  ///
  /// Throws a [FormatException] if [json] is not a list of releases.
  static List<GithubRelease> listFromJson(Object? json) {
    if (json is! List<Object?>) {
      throw const FormatException('Releases: not a JSON array');
    }
    return [for (final item in json) ?fromJson(item)]
      ..sort((a, b) => b.version.compareTo(a.version));
  }

  ReleaseAsset? asset(String name) {
    for (final asset in assets) {
      if (asset.name == name) return asset;
    }
    return null;
  }

  /// The APK to install on a device whose primary ABI is [abi] (for example
  /// `arm64-v8a`, from `Build.SUPPORTED_ABIS`): the APK built for that ABI,
  /// or else the universal APK. `null` if the release has neither.
  ///
  /// Asset names are set by `.github/workflows/release.yml`.
  ReleaseAsset? apkFor(String? abi) =>
      (abi == null ? null : asset('envelo-$version-$abi.apk')) ??
      asset('envelo-$version-universal.apk');

  /// The asset listing the SHA-256 of every APK.
  ReleaseAsset? get checksums => asset(checksumsAssetName);

  static const checksumsAssetName = 'SHA256SUMS';
}

/// Parses a `SHA256SUMS` file, in the format written by `sha256sum`: one
/// `<hex digest>  <file name>` per line (a `*` before the name marks binary
/// mode). Returns lowercase digests by file name; other lines are ignored.
Map<String, String> parseSha256Sums(String text) {
  final line = RegExp(r'^([0-9a-fA-F]{64}) [ *](.+)$');
  return {
    for (final raw in const LineSplitter().convert(text))
      if (line.firstMatch(raw.trim()) case final match?)
        match[2]!.trim(): match[1]!.toLowerCase(),
  };
}
