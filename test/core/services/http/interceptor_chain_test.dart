import 'dart:async';

import 'package:dio/dio.dart';
import 'package:duality/core/services/client_info/client_info.dart';
import 'package:duality/core/services/connectivity/app_config.dart';
import 'package:duality/core/services/connectivity/app_config_service.dart';
import 'package:duality/core/services/http/auth_interceptor.dart';
import 'package:duality/core/services/http/endpoint_fallback_interceptor.dart';
import 'package:duality/features/application/data/datasources/app_inner_datasource.dart';
import 'package:duality/features/application/presentation/bloc/app_bloc.dart';
import 'package:duality/features/auth/data/datasources/local/auth_local_datasource.dart';
import 'package:duality/features/auth/data/models/token_model.dart';
import 'package:duality/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAppConfigService extends Mock implements AppConfigService {}

class MockAuthLocalDatasource extends Mock implements AuthLocalDatasource {}

class MockAuthRepository extends Mock implements AuthRepository {}

class MockAppInnerDatasource extends Mock implements AppInnerDatasource {}

class MockClientInfoService extends Mock implements ClientInfoService {}

void main() {
  group('Interceptor Chain Integration', () {
    late MockAppConfigService mockAppConfigService;
    late MockAuthLocalDatasource mockLocalDatasource;
    late MockAuthRepository mockAuthRepository;
    late MockAppInnerDatasource mockAppInnerDatasource;
    late MockClientInfoService mockClientInfoService;
    late EndpointFallbackInterceptor endpointInterceptor;
    late AuthInterceptor authInterceptor;
    late Dio dio;

    const testConfig = AppConfig(
      touchEndpoint: 'https://touch.example.com',
      apiEndpoints: [
        'https://api1.example.com',
        'https://api2.example.com',
      ],
      connectionConfigUrl: 'https://config.example.com',
      endpointStoreKey: 'test_key',
    );

    final testToken = TokenModel(
      accessToken: 'test_access_token',
      refreshToken: 'test_refresh_token',
      requireChallenge: false,
    );

    setUp(() {
      mockAppConfigService = MockAppConfigService();
      mockLocalDatasource = MockAuthLocalDatasource();
      mockAuthRepository = MockAuthRepository();
      mockAppInnerDatasource = MockAppInnerDatasource();
      mockClientInfoService = MockClientInfoService();

      when(() => mockAppConfigService.defaultEndpoint)
          .thenReturn('https://api1.example.com');
      when(() => mockAppConfigService.config).thenReturn(testConfig);
      when(() => mockAppConfigService.setDefaultEndpoint(any()))
          .thenAnswer((_) async {});

      when(() => mockLocalDatasource.getTokenModel())
          .thenAnswer((_) async => testToken);
      when(() => mockLocalDatasource.deleteTokenModel())
          .thenAnswer((_) async {});
      when(() => mockClientInfoService.versionWithBuild).thenReturn('1.0.0+1');
      when(() => mockClientInfoService.fingerprint).thenReturn('fingerprint');
      when(() => mockAppInnerDatasource.appStream)
          .thenReturn(StreamController<AppEvent>.broadcast());

      endpointInterceptor = EndpointFallbackInterceptor(mockAppConfigService);
      authInterceptor = AuthInterceptor(
        mockLocalDatasource,
        mockAuthRepository,
        mockAppInnerDatasource,
        mockClientInfoService,
      );

      dio = Dio()
        ..interceptors.addAll([
          endpointInterceptor, // First: endpoint fallback
          authInterceptor, // Second: auth
        ]);
    });

    group('interceptor order', () {
      test('endpoint fallback runs before auth on request', () async {
        final interceptorOrder = <String>[];

        // Create test interceptors that track order
        final testEndpointInterceptor = _OrderTrackingInterceptor(
          'endpoint',
          interceptorOrder,
          onRequestCallback: (options, handler) {
            options.baseUrl = 'https://api1.example.com';
            handler.next(options);
          },
        );
        final testAuthInterceptor = _OrderTrackingInterceptor(
          'auth',
          interceptorOrder,
          onRequestCallback: (options, handler) {
            options.headers['Authorization'] = 'Bearer token';
            handler.next(options);
          },
        );

        final testDio = Dio()
          ..interceptors.addAll([
            testEndpointInterceptor,
            testAuthInterceptor,
          ]);

        try {
          await testDio.get('/v1/test');
        } catch (_) {
          // Expected to fail since we don't have a real server
        }

        // Verify request order (first two items)
        expect(interceptorOrder.take(2).toList(), ['endpoint_request', 'auth_request']);
      });
    });

    group('error handling flow', () {
      test('5xx error goes to endpoint fallback first', () {
        // Verify interceptor chain handles errors correctly
        // EndpointFallbackInterceptor should handle 5xx and transport errors
        // AuthInterceptor should handle 401 errors

        final options = RequestOptions(
          path: 'https://api1.example.com/v1/test',
          extra: {'_endpoint_fallback_request_id': 'test_id'},
        );
        final error = DioException(
          requestOptions: options,
          response: Response(requestOptions: options, statusCode: 500),
          type: DioExceptionType.badResponse,
        );

        final handler = _MockErrorInterceptorHandler();
        endpointInterceptor.onError(error, handler);

        // Should try to switch endpoint
        verify(() => mockAppConfigService.setDefaultEndpoint(any())).called(1);
      });

      test('401 error skips endpoint fallback and goes to auth', () {
        when(() => mockAuthRepository.refresh())
            .thenThrow(Exception('Refresh failed'));

        final options = RequestOptions(
          path: 'https://api1.example.com/v1/test',
          extra: {'_endpoint_fallback_request_id': 'test_id'},
        );
        final error = DioException(
          requestOptions: options,
          response: Response(requestOptions: options, statusCode: 401),
          type: DioExceptionType.badResponse,
        );

        // First interceptor (endpoint fallback) should pass through 401
        final endpointHandler = _MockErrorInterceptorHandler();
        endpointInterceptor.onError(error, endpointHandler);
        expect(endpointHandler.nextCalled, isTrue);
        verifyNever(() => mockAppConfigService.setDefaultEndpoint(any()));

        // Auth interceptor should handle 401
        final authHandler = _MockErrorInterceptorHandler();
        authInterceptor.onError(error, authHandler);
        verify(() => mockAuthRepository.refresh()).called(1);
      });
    });

    group('combined scenarios', () {
      test('successful request flow', () async {
        final options = RequestOptions(path: '/v1/users');

        // Endpoint interceptor sets baseUrl
        final endpointHandler = _MockRequestInterceptorHandler();
        endpointInterceptor.onRequest(options, endpointHandler);
        expect(endpointHandler.lastOptions?.baseUrl, 'https://api1.example.com');

        // Auth interceptor adds headers
        final authHandler = _MockRequestInterceptorHandler();
        await authInterceptor.onRequest(endpointHandler.lastOptions!, authHandler);
        expect(
          authHandler.lastOptions?.headers['Authorization'],
          'Bearer test_access_token',
        );
      });

      test('endpoint fallback after multiple failures', () {
        when(() => mockAppConfigService.defaultEndpoint)
            .thenReturn('https://api1.example.com');

        const requestId = 'multi_fail_request';

        // First failure - should switch to api2
        final options1 = RequestOptions(
          path: 'https://api1.example.com/v1/test',
          extra: {'_endpoint_fallback_request_id': requestId},
        );
        endpointInterceptor.onError(
          DioException(
            requestOptions: options1,
            response: Response(requestOptions: options1, statusCode: 500),
            type: DioExceptionType.badResponse,
          ),
          _MockErrorInterceptorHandler(),
        );
        verify(() => mockAppConfigService.setDefaultEndpoint('https://api2.example.com'))
            .called(1);

        // Second failure - all exhausted
        final options2 = RequestOptions(
          path: 'https://api2.example.com/v1/test',
          extra: {'_endpoint_fallback_request_id': requestId},
        );
        final handler2 = _MockErrorInterceptorHandler();
        endpointInterceptor.onError(
          DioException(
            requestOptions: options2,
            response: Response(requestOptions: options2, statusCode: 500),
            type: DioExceptionType.badResponse,
          ),
          handler2,
        );

        // Should give up and pass error through
        expect(handler2.nextCalled, isTrue);
      });
    });
  });
}

/// Helper interceptor that tracks call order
class _OrderTrackingInterceptor extends Interceptor {
  final String name;
  final List<String> orderList;
  final void Function(RequestOptions, RequestInterceptorHandler)? onRequestCallback;
  final void Function(DioException, ErrorInterceptorHandler)? onErrorCallback;

  _OrderTrackingInterceptor(
    this.name,
    this.orderList, {
    this.onRequestCallback,
    this.onErrorCallback,
  });

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    orderList.add('${name}_request');
    if (onRequestCallback != null) {
      onRequestCallback!(options, handler);
    } else {
      handler.next(options);
    }
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    orderList.add('${name}_error');
    if (onErrorCallback != null) {
      onErrorCallback!(err, handler);
    } else {
      handler.next(err);
    }
  }
}

class _MockRequestInterceptorHandler extends RequestInterceptorHandler {
  bool nextCalled = false;
  RequestOptions? lastOptions;

  @override
  void next(RequestOptions options) {
    nextCalled = true;
    lastOptions = options;
  }
}

class _MockErrorInterceptorHandler extends ErrorInterceptorHandler {
  bool nextCalled = false;
  bool resolveCalled = false;

  @override
  void next(DioException err) {
    nextCalled = true;
  }

  @override
  void resolve(Response response) {
    resolveCalled = true;
  }
}
