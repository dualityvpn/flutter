import 'dart:convert';

import 'package:duality/core/services/connectivity/app_config.dart';
import 'package:duality/core/services/connectivity/app_config_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppConfigServiceImpl', () {
    // The configuration a build gets from its env file (see deps/env/example.json).
    final defaultConfig = AppConfig.fromBuildValues(
      environment: 'dev',
      touchEndpoint: 'https://api.example.com',
      apiEndpoints: 'https://api1.example.com,https://api2.example.com',
      connectionConfigUrl: 'https://config.example.com/hosts',
    );

    late SharedPreferences prefs;
    late AppConfigServiceImpl service;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      service = AppConfigServiceImpl.withDefaultConfig(prefs, defaultConfig);
    });

    group('initialize', () {
      test('loads default config when no stored config exists', () async {
        await service.initialize();

        expect(service.config, defaultConfig);
        expect(service.defaultEndpoint, defaultConfig.apiEndpoints.first);
      });

      test('loads stored config when it exists', () async {
        // The service looks the stored config up under the store key of the
        // environment's default config, the only key it knows before loading.
        final storedConfig = AppConfig(
          touchEndpoint: 'https://stored.touch.com',
          apiEndpoints: const ['https://stored.api1.com', 'https://stored.api2.com'],
          connectionConfigUrl: 'https://stored.config.com',
          endpointStoreKey: defaultConfig.endpointStoreKey,
        );

        await prefs.setString(
          '${storedConfig.endpointStoreKey}app_config',
          jsonEncode(storedConfig.toJson()),
        );

        // Re-create service to test initialization with stored config
        service = AppConfigServiceImpl.withDefaultConfig(prefs, defaultConfig);
        await service.initialize();

        expect(service.config.touchEndpoint, storedConfig.touchEndpoint);
        expect(service.config.apiEndpoints, storedConfig.apiEndpoints);
      });

      test('loads stored endpoint when it exists', () async {
        const storedEndpoint = 'https://stored.endpoint.com';

        await prefs.setString(
          '${defaultConfig.endpointStoreKey}default_endpoint',
          storedEndpoint,
        );

        await service.initialize();

        expect(service.defaultEndpoint, storedEndpoint);
      });

      test('uses first endpoint when no stored endpoint exists', () async {
        await service.initialize();

        expect(service.defaultEndpoint, defaultConfig.apiEndpoints.first);
      });

      test('handles invalid stored JSON gracefully', () async {
        await prefs.setString(
          '${defaultConfig.endpointStoreKey}app_config',
          'invalid json',
        );

        await service.initialize();

        // Should fall back to default config
        expect(service.config, defaultConfig);
      });
    });

    group('a build without backend addresses', () {
      test('starts with an empty default endpoint instead of failing', () async {
        service = AppConfigServiceImpl.withDefaultConfig(
          prefs,
          AppConfig.fromBuildValues(
            environment: '',
            touchEndpoint: '',
            apiEndpoints: '',
            connectionConfigUrl: '',
          ),
        );

        await service.initialize();

        expect(service.config.apiEndpoints, isEmpty);
        expect(service.defaultEndpoint, isEmpty);
      });

      test('the service built by DI reads the build-time values', () async {
        // `flutter test` passes no env file: every value is absent.
        service = AppConfigServiceImpl(prefs);

        await service.initialize();

        expect(service.config, AppConfig.defaultForEnvironment());
      });
    });

    group('updateConfig', () {
      setUp(() async {
        await service.initialize();
      });

      test('updates config in memory', () async {
        const newConfig = AppConfig(
          touchEndpoint: 'https://new.touch.com',
          apiEndpoints: ['https://new.api1.com', 'https://new.api2.com'],
          connectionConfigUrl: 'https://new.config.com',
          endpointStoreKey: 'new_key',
        );

        await service.updateConfig(newConfig);

        expect(service.config, newConfig);
      });

      test('persists config to SharedPreferences', () async {
        const newConfig = AppConfig(
          touchEndpoint: 'https://new.touch.com',
          apiEndpoints: ['https://new.api1.com', 'https://new.api2.com'],
          connectionConfigUrl: 'https://new.config.com',
          endpointStoreKey: 'new_key',
        );

        await service.updateConfig(newConfig);

        final storedJson = prefs.getString('${newConfig.endpointStoreKey}app_config');
        expect(storedJson, isNotNull);

        final storedConfig = AppConfig.fromJson(jsonDecode(storedJson!));
        expect(storedConfig, newConfig);
      });

      test('resets defaultEndpoint to first endpoint when config changes', () async {
        const newConfig = AppConfig(
          touchEndpoint: 'https://new.touch.com',
          apiEndpoints: ['https://new.first.com', 'https://new.second.com'],
          connectionConfigUrl: 'https://new.config.com',
          endpointStoreKey: 'new_key',
        );

        await service.updateConfig(newConfig);

        expect(service.defaultEndpoint, 'https://new.first.com');
      });

      test('does not update if config is equal', () async {
        final initialConfig = service.config;

        // Set a different endpoint first
        await service.setDefaultEndpoint('https://custom.endpoint.com');
        expect(service.defaultEndpoint, 'https://custom.endpoint.com');

        // Update with equal config - should not reset endpoint
        await service.updateConfig(initialConfig);

        expect(service.defaultEndpoint, 'https://custom.endpoint.com');
      });
    });

    group('setDefaultEndpoint', () {
      setUp(() async {
        await service.initialize();
      });

      test('updates endpoint in memory', () async {
        const newEndpoint = 'https://new.endpoint.com';

        await service.setDefaultEndpoint(newEndpoint);

        expect(service.defaultEndpoint, newEndpoint);
      });

      test('persists endpoint to SharedPreferences', () async {
        const newEndpoint = 'https://new.endpoint.com';

        await service.setDefaultEndpoint(newEndpoint);

        final storedEndpoint = prefs.getString(
          '${service.config.endpointStoreKey}default_endpoint',
        );
        expect(storedEndpoint, newEndpoint);
      });
    });

    group('touchEndpoint', () {
      setUp(() async {
        await service.initialize();
      });

      test('returns touchEndpoint from config', () {
        expect(service.touchEndpoint, service.config.touchEndpoint);
      });
    });
  });
}
