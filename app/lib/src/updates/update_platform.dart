import 'dart:io';

import 'package:flutter/services.dart';

/// What the updater needs from the operating system.
abstract interface class UpdatePlatform {
  /// The device's preferred ABI, such as `arm64-v8a`.
  Future<String?> primaryAbi();

  /// Where updates are downloaded. Its files can be handed to the installer.
  Future<Directory> updatesDirectory();

  /// Whether the user allowed Envelo to install apps.
  Future<bool> canInstallPackages();

  /// Opens the system screen where the user allows Envelo to install apps.
  Future<void> openInstallSettings();

  /// Hands [apk] to the system installer, which asks the user to confirm.
  Future<void> installApk(File apk);
}

/// Talks to `MainActivity.kt` over a method channel.
class AndroidUpdatePlatform implements UpdatePlatform {
  const AndroidUpdatePlatform();

  static const _channel = MethodChannel('io.github.florianruen.envelo/updates');

  @override
  Future<String?> primaryAbi() => _channel.invokeMethod<String>('primaryAbi');

  @override
  Future<Directory> updatesDirectory() async {
    final path = await _channel.invokeMethod<String>('updatesDirectory');
    if (path == null) {
      throw PlatformException(code: 'no_directory');
    }
    return Directory(path);
  }

  @override
  Future<bool> canInstallPackages() async =>
      await _channel.invokeMethod<bool>('canInstallPackages') ?? false;

  @override
  Future<void> openInstallSettings() =>
      _channel.invokeMethod<void>('openInstallSettings');

  @override
  Future<void> installApk(File apk) =>
      _channel.invokeMethod<void>('installApk', {'path': apk.path});
}
