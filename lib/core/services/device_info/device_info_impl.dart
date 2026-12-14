import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:duality/core/services/device_info/device_info.dart';
import 'package:duality/features/auth/data/models/device_type.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

@Singleton(as: DeviceInfo)
class DeviceInfoImpl implements DeviceInfo {
  final DeviceInfoPlugin _deviceInfo;
  DeviceInfoImpl(this._deviceInfo);

  @override
  Future<String> getDeviceId() async {
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => (await _deviceInfo.androidInfo).id,
      TargetPlatform.iOS => (await _deviceInfo.iosInfo).identifierForVendor ?? 'unknown',
      TargetPlatform.linux => (await _deviceInfo.linuxInfo).id,
      TargetPlatform.windows => (await _deviceInfo.windowsInfo).deviceId,
      TargetPlatform.macOS => (await _deviceInfo.macOsInfo).systemGUID ?? 'unknown',
      _ => '',
    };
  }

  @override
  DeviceType getDeviceType() {
    if (Platform.isIOS) return DeviceType.apple;
    return DeviceType.google;
  }
}
