import 'dart:convert';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:duality/core/services/client_info/client_info.dart';
import 'package:duality/core/services/package_info/package_info.dart';
import 'package:injectable/injectable.dart';

@Singleton(as: ClientInfoService)
class ClientInfoImpl implements ClientInfoService {
  final PackageInfoService _packageInfoService;
  final DeviceInfoPlugin _deviceInfoPlugin;

  late String _versionWithBuild;
  late String _fingerprint;

  ClientInfoImpl(this._packageInfoService, this._deviceInfoPlugin);

  @override
  String get versionWithBuild => _versionWithBuild;

  @override
  String get fingerprint => _fingerprint;

  @PostConstruct(preResolve: true)
  Future<void> initialize() async {
    final info = await _packageInfoService.packageInfo();
    _versionWithBuild = '${info.version}+${info.buildNumber}';
    _fingerprint = await _generateFingerprint();
  }

  /// Generates fingerprint: base64(deviceId-model)
  Future<String> _generateFingerprint() async {
    String deviceId;
    String model;

    if (Platform.isAndroid) {
      final androidInfo = await _deviceInfoPlugin.androidInfo;
      deviceId = androidInfo.id;
      model = androidInfo.model;
    } else if (Platform.isIOS) {
      final iosInfo = await _deviceInfoPlugin.iosInfo;
      deviceId = iosInfo.identifierForVendor ?? 'unknown';
      model = iosInfo.model;
    } else if (Platform.isMacOS) {
      final macInfo = await _deviceInfoPlugin.macOsInfo;
      deviceId = macInfo.systemGUID ?? 'unknown';
      model = macInfo.model;
    } else {
      return 'unknown';
    }

    final fingerprintString = '$deviceId-$model';
    return base64Encode(utf8.encode(fingerprintString));
  }
}
