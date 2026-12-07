import 'package:flutter/foundation.dart';

/// A stable release version, `MAJOR.MINOR.PATCH`, as in the `vX.Y.Z` tags.
@immutable
class ReleaseVersion implements Comparable<ReleaseVersion> {
  const ReleaseVersion(this.major, this.minor, this.patch);

  final int major;
  final int minor;
  final int patch;

  static final _pattern = RegExp(
    r'^v?(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)'
    r'(-[0-9A-Za-z.-]+)?(\+[0-9A-Za-z.-]+)?$',
  );

  /// Parses `1.2.3` or `v1.2.3`. Build metadata (`+…`) is ignored.
  ///
  /// Returns `null` for anything else: prereleases (`1.2.3-beta.1`) are never
  /// offered as updates, and a development build (`dev`) never updates.
  static ReleaseVersion? tryParse(String text) {
    final match = _pattern.firstMatch(text.trim());
    if (match == null || match[4] != null) return null;
    // tryParse: absurdly long numbers do not fit in an int.
    final major = int.tryParse(match[1]!);
    final minor = int.tryParse(match[2]!);
    final patch = int.tryParse(match[3]!);
    if (major == null || minor == null || patch == null) return null;
    return ReleaseVersion(major, minor, patch);
  }

  @override
  int compareTo(ReleaseVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  bool operator >(ReleaseVersion other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) =>
      other is ReleaseVersion &&
      other.major == major &&
      other.minor == minor &&
      other.patch == patch;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}
