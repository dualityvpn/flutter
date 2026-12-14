import 'package:duality/core/services/installation/installation_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

@Singleton(as: InstallationService)
class InstallationServiceImpl implements InstallationService {
  static const MethodChannel _channel = MethodChannel('com.duality.vpn/tunnel');

  final LoggerService _logger;

  InstallationServiceImpl(this._logger);

  @override
  Future<bool> isInstalledFromApk() async {
    // Check if Play Store mode is forced via dart-define (for development)
    const bool forcePlayStore = bool.fromEnvironment('FORCE_PLAY_STORE', defaultValue: false);
    if (forcePlayStore) {
      _logger.log('Forced Play Store mode via FORCE_PLAY_STORE flag');
      return false; // Simulate Play Store installation
    }

    // Only Android supports APK detection
    if (defaultTargetPlatform != TargetPlatform.android) {
      return false; // iOS always uses App Store
    }

    try {
      final bool? isApk = await _channel.invokeMethod<bool>('isInstalledFromApk');
      _logger.log('Is installed from APK: $isApk');
      return isApk ?? false; // Default to false (Play Store) if null
    } catch (e) {
      _logger.handle(
        e,
        msg: 'Failed to detect APK installation, defaulting to Play Store',
      );
      return false; // Safe default: use Play Store flow
    }
  }

  @override
  Future<PurchaseChannel> purchaseChannel() async => switch (defaultTargetPlatform) {
    TargetPlatform.android => await isInstalledFromApk() ? PurchaseChannel.webCheckout : PurchaseChannel.store,
    TargetPlatform.iOS => PurchaseChannel.store,
    _ => PurchaseChannel.webCheckout,
  };
}
