import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:duality/core/constants/environment_constants.dart';
import 'package:duality/core/services/connectivity/app_config.dart';
import 'package:duality/core/services/connectivity/app_config_service.dart';
import 'package:duality/core/services/connectivity/decryption_service.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

abstract interface class ConnectivityHostsService {
  Future<void> fetchAndUpdateConfig();
}

@Singleton(as: ConnectivityHostsService)
class ConnectivityHostsServiceImpl implements ConnectivityHostsService {
  final AppConfigService _appConfigService;

  ConnectivityHostsServiceImpl(this._appConfigService);

  @override
  Future<void> fetchAndUpdateConfig() async {
    try {
      final configUrl = _appConfigService.config.connectionConfigUrl;
      if (configUrl.isEmpty) {
        debugPrint(
          'ConnectivityHostsService: connectivity_config_url is absent from the '
          'build-time values, the remote configuration is not fetched',
        );
        return;
      }

      // Use plain Dio without interceptors to fetch config
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      final response = await dio.get<String>(configUrl);
      final encryptedBase64 = response.data;

      if (encryptedBase64 == null || encryptedBase64.isEmpty) {
        debugPrint('ConnectivityHostsService: Empty response from config URL');
        return;
      }

      final decryptedJson = DecryptionService.decrypt(
        encryptedBase64: encryptedBase64,
        password: EnvironmentConstants.encryptionPassword,
        saltBase64: EnvironmentConstants.encryptionSalt,
        ivBase64: EnvironmentConstants.encryptionIv,
      );

      final config =
          AppConfig.fromJson(jsonDecode(decryptedJson) as Map<String, dynamic>);
      await _appConfigService.updateConfig(config);

      debugPrint('ConnectivityHostsService: Config updated successfully');
    } catch (e) {
      // Silently fail - use cached/default config
      debugPrint('ConnectivityHostsService: Cannot fetch new configuration: $e');
    }
  }
}
