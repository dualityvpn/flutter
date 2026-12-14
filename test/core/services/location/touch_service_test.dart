import 'package:dio/dio.dart';
import 'package:duality/core/services/location/data/datasources/remote/touch_remote_datasource.dart';
import 'package:duality/core/services/location/data/models/touch_info.dart';
import 'package:duality/core/services/location/data/models/touch_info_response.dart';
import 'package:duality/core/services/location/touch_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/features/shared/data/models/api_response.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockTouchRemoteDatasource extends Mock implements TouchRemoteDatasource {}

class MockLoggerService extends Mock implements LoggerService {}

/// The body of `GET /v1/client/connection/touch` as the backend sends it.
Map<String, dynamic> touchBody(Map<String, dynamic>? locationInfo) => <String, dynamic>{
  'meta': null,
  'errors': <dynamic>[],
  'data': <String, dynamic>{'location_info': locationInfo},
};

Map<String, dynamic> locationInfo(String countryCode) => <String, dynamic>{
  'country_code': countryCode,
  'isp': 'Example ISP',
  'is_mobile_isp': false,
  'ip_address': '198.51.100.7',
};

TouchInfoResponse parse(Map<String, dynamic> body) =>
    ApiResponse.fromJson(body, TouchInfoResponse.fromJsonModel).getData();

void main() {
  group('Touch response', () {
    test('reads the country code from location_info', () {
      expect(parse(touchBody(locationInfo('DE'))).locationInfo?.countryCode, 'DE');
    });

    test('has no location when the backend sends none', () {
      expect(parse(touchBody(null)).locationInfo, isNull);
    });
  });

  group('TouchService', () {
    late MockTouchRemoteDatasource datasource;
    late TouchService service;

    void answer(String? countryCode) {
      when(() => datasource.getTouchInfo()).thenAnswer(
        (_) async => TouchInfoResponse(
          locationInfo: countryCode == null ? null : TouchInfo(countryCode: countryCode),
        ),
      );
    }

    setUp(() {
      datasource = MockTouchRemoteDatasource();
      final MockLoggerService logger = MockLoggerService();
      when(() => logger.handle(any(), stackTrace: any(named: 'stackTrace'))).thenReturn(null);
      service = TouchServiceImpl(datasource, logger);
    });

    test('takes the country from the backend, upper-case', () async {
      answer('de');
      await service.init();
      expect(service.countryCode, 'DE');
    });

    test('the country is unknown before the first answer', () {
      expect(service.countryCode, isNull);
    });

    for (final String unknown in <String>['UNKNOWN', '', 'D1']) {
      test('the country is unknown when the backend answers "$unknown"', () async {
        answer(unknown);
        await service.init();
        expect(service.countryCode, isNull);
      });
    }

    test('the country is unknown when the backend sends no location', () async {
      answer(null);
      await service.init();
      expect(service.countryCode, isNull);
    });

    test('the country is unknown when the request fails, and nothing else is asked', () async {
      when(() => datasource.getTouchInfo()).thenThrow(
        DioException(requestOptions: RequestOptions(path: '/v1/client/connection/touch')),
      );
      await service.init();
      expect(service.countryCode, isNull);
      verify(() => datasource.getTouchInfo()).called(1);
    });

    test('a failed request keeps the country of the last answer', () async {
      answer('FR');
      await service.init();
      when(() => datasource.getTouchInfo()).thenThrow(Exception('timeout'));
      await service.init();
      expect(service.countryCode, 'FR');
    });

    test('an UNKNOWN answer replaces the country of the last answer', () async {
      answer('FR');
      await service.init();
      answer('UNKNOWN');
      await service.init();
      expect(service.countryCode, isNull);
    });
  });
}
