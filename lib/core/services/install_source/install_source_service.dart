import 'dart:io';

import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

/// Service to determine app installation source
/// Used for Adapty segmentation (APK vs Store users)
abstract interface class InstallSourceService {
  /// Returns the installation source:
  /// - 'app_store' for iOS
  /// - 'google_play' for Android Play Store
  /// - 'apk_direct' for Android sideloaded APK
  Future<String> getInstallSource();

  /// Returns true if app was installed from APK (Android only)
  Future<bool> isInstalledFromApk();
}

@LazySingleton(as: InstallSourceService)
class InstallSourceServiceImpl implements InstallSourceService {
  static const _channel = MethodChannel('com.duality.vpn/tunnel');

  /// Debug flag to simulate Play Store install (for testing paywalls via ADB)
  static const _forcePlayStore = bool.fromEnvironment('FORCE_PLAY_STORE', defaultValue: false);

  String? _cachedSource;

  @override
  Future<bool> isInstalledFromApk() async {
    // Allow overriding for debug/testing
    if (_forcePlayStore) {
      return false;
    }

    if (Platform.isAndroid) {
      try {
        final result = await _channel.invokeMethod<bool>('isInstalledFromApk');
        return result ?? true;
      } catch (e) {
        // Default to APK if error (safer for payment flow)
        return true;
      }
    }
    return false; // iOS is always from App Store
  }

  @override
  Future<String> getInstallSource() async {
    if (_cachedSource != null) return _cachedSource!;

    if (Platform.isIOS) {
      _cachedSource = 'app_store';
    } else if (Platform.isAndroid) {
      final isApk = await isInstalledFromApk();
      _cachedSource = isApk ? 'apk_direct' : 'google_play';
    } else {
      _cachedSource = 'unknown';
    }

    return _cachedSource!;
  }
}
