import 'dart:io';

import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/system_vpn_settings/system_vpn_settings_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: SystemVpnSettingsService)
class SystemVpnSettingsServiceImpl implements SystemVpnSettingsService {
  static const MethodChannel _channel = MethodChannel('com.duality.vpn/tunnel');

  final LoggerService _logger;
  final bool _isAndroid;

  SystemVpnSettingsServiceImpl(LoggerService logger)
      : this.forPlatform(logger, isAndroid: Platform.isAndroid);

  @visibleForTesting
  SystemVpnSettingsServiceImpl.forPlatform(this._logger, {required bool isAndroid})
      : _isAndroid = isAndroid;

  @override
  Future<void> openVpnSettings() async {
    if (!_isAndroid) {
      return;
    }

    try {
      await _channel.invokeMethod<void>('openVpnSettings');
    } catch (e) {
      _logger.handle(e, msg: 'Failed to open the system VPN settings');
    }
  }
}
