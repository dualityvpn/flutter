import 'dart:convert';

import 'package:duality/core/services/connectivity/app_config.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class AppConfigService {
  AppConfig get config;

  /// Empty when the build-time values hold no API endpoint and none is stored.
  String get defaultEndpoint;
  String get touchEndpoint;
  Future<void> setDefaultEndpoint(String endpoint);
  Future<void> updateConfig(AppConfig config);
  Future<void> initialize();
}

@Singleton(as: AppConfigService)
class AppConfigServiceImpl implements AppConfigService {
  final SharedPreferences _prefs;

  AppConfig _config;
  late String _defaultEndpoint;

  AppConfigServiceImpl(SharedPreferences prefs)
      : this.withDefaultConfig(prefs, AppConfig.defaultForEnvironment());

  @visibleForTesting
  AppConfigServiceImpl.withDefaultConfig(this._prefs, this._config);

  String get _configKey => '${_config.endpointStoreKey}app_config';
  String get _endpointKey => '${_config.endpointStoreKey}default_endpoint';

  @override
  AppConfig get config => _config;

  @override
  String get defaultEndpoint => _defaultEndpoint;

  @override
  String get touchEndpoint => _config.touchEndpoint;

  @override
  @PostConstruct(preResolve: true)
  Future<void> initialize() async {
    // Load stored config or use default
    final storedJson = _prefs.getString(_configKey);
    if (storedJson != null) {
      try {
        _config = AppConfig.fromJson(jsonDecode(storedJson) as Map<String, dynamic>);
      } catch (_) {
        // Invalid stored config, use default
      }
    }

    // Load stored endpoint or use first from config
    _defaultEndpoint = _prefs.getString(_endpointKey) ?? _config.apiEndpoints.firstOrNull ?? '';
    if (_defaultEndpoint.isEmpty) {
      debugPrint(
        'AppConfigService: no API endpoint. api_endpoints is absent from the '
        'build-time values (deps/env/example.json lists the keys)',
      );
    }
  }

  @override
  Future<void> updateConfig(AppConfig config) async {
    if (_config == config) return;

    _config = config;
    await _prefs.setString(_configKey, jsonEncode(config.toJson()));

    // Reset to first endpoint when config changes (matches iOS)
    if (config.apiEndpoints.isNotEmpty) {
      await setDefaultEndpoint(config.apiEndpoints.first);
    }
  }

  @override
  Future<void> setDefaultEndpoint(String endpoint) async {
    _defaultEndpoint = endpoint;
    await _prefs.setString(_endpointKey, endpoint);
  }
}
