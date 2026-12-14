import 'dart:convert';

import 'package:duality/core/services/connectivity/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig', () {
    // What deps/env/dev.json and deps/env/prod.json give a build, with example hosts.
    final staging = AppConfig.fromBuildValues(
      environment: 'dev',
      touchEndpoint: 'https://api.example.com',
      apiEndpoints: 'https://api1.example.com,https://api2.example.com',
      connectionConfigUrl: 'https://config.example.com/staging',
    );
    final production = AppConfig.fromBuildValues(
      environment: 'prod',
      touchEndpoint: 'https://api.example.com',
      apiEndpoints: 'https://api3.example.com,https://api4.example.com',
      connectionConfigUrl: 'https://config.example.com/production',
    );

    group('fromBuildValues', () {
      test('takes every address from the build-time values', () {
        expect(staging.touchEndpoint, 'https://api.example.com');
        expect(staging.apiEndpoints, ['https://api1.example.com', 'https://api2.example.com']);
        expect(staging.connectionConfigUrl, 'https://config.example.com/staging');
      });

      test('keeps the order of api_endpoints and ignores spaces and empty items', () {
        final config = AppConfig.fromBuildValues(
          environment: 'dev',
          touchEndpoint: 'https://api.example.com',
          apiEndpoints: ' https://api2.example.com, https://api1.example.com ,,',
          connectionConfigUrl: 'https://config.example.com/staging',
        );

        expect(config.apiEndpoints, ['https://api2.example.com', 'https://api1.example.com']);
      });

      test('picks the store key by env', () {
        expect(staging.endpointStoreKey, 'remote_endpoint_url_dev_v2');
        expect(production.endpointStoreKey, 'remote_endpoint_url_prod_v2');
      });

      test('has no address when the build got none', () {
        final config = AppConfig.fromBuildValues(
          environment: '',
          touchEndpoint: '',
          apiEndpoints: '',
          connectionConfigUrl: '',
        );

        expect(config.touchEndpoint, isEmpty);
        expect(config.apiEndpoints, isEmpty);
        expect(config.connectionConfigUrl, isEmpty);
        expect(config.endpointStoreKey, 'remote_endpoint_url_dev_v2');
      });
    });

    group('JSON serialization', () {
      test('serializes to JSON correctly', () {
        final config = staging;
        final json = config.toJson();

        expect(json['touch_endpoint'], config.touchEndpoint);
        expect(json['api_endpoints'], config.apiEndpoints);
        expect(json['connection_config_url'], config.connectionConfigUrl);
        expect(json['endpoint_store_key'], config.endpointStoreKey);
      });

      test('deserializes from JSON correctly', () {
        final json = {
          'touch_endpoint': 'https://test.example.com',
          'api_endpoints': ['https://api1.example.com', 'https://api2.example.com'],
          'connection_config_url': 'https://config.example.com',
          'endpoint_store_key': 'test_key',
        };

        final config = AppConfig.fromJson(json);

        expect(config.touchEndpoint, 'https://test.example.com');
        expect(config.apiEndpoints, ['https://api1.example.com', 'https://api2.example.com']);
        expect(config.connectionConfigUrl, 'https://config.example.com');
        expect(config.endpointStoreKey, 'test_key');
      });

      test('round-trips through JSON correctly', () {
        final original = production;
        final json = original.toJson();
        final decoded = AppConfig.fromJson(json);

        expect(decoded, original);
      });

      test('handles JSON string encoding/decoding', () {
        final original = staging;
        final jsonString = jsonEncode(original.toJson());
        final decoded = AppConfig.fromJson(jsonDecode(jsonString));

        expect(decoded, original);
      });
    });

    group('equality', () {
      test('equal configs are equal', () {
        final config1 = staging;
        final config2 = AppConfig.fromJson(staging.toJson());

        expect(config1, config2);
        expect(config1.hashCode, config2.hashCode);
      });

      test('different configs are not equal', () {
        expect(staging, isNot(production));
      });

      test('configs with different endpoints are not equal', () {
        const config1 = AppConfig(
          touchEndpoint: 'https://test.com',
          apiEndpoints: ['https://api1.com'],
          connectionConfigUrl: 'https://config.com',
          endpointStoreKey: 'key',
        );

        const config2 = AppConfig(
          touchEndpoint: 'https://test.com',
          apiEndpoints: ['https://api2.com'],
          connectionConfigUrl: 'https://config.com',
          endpointStoreKey: 'key',
        );

        expect(config1, isNot(config2));
      });
    });
  });
}
