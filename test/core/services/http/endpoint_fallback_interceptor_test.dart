import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:duality/core/services/connectivity/app_config.dart';
import 'package:duality/core/services/connectivity/app_config_service.dart';
import 'package:duality/core/services/http/endpoint_fallback_interceptor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAppConfigService extends Mock implements AppConfigService {}

void main() {
  group('EndpointFallbackInterceptor', () {
    late MockAppConfigService mockAppConfigService;
    late EndpointFallbackInterceptor interceptor;

    const testConfig = AppConfig(
      touchEndpoint: 'https://touch.example.com',
      apiEndpoints: [
        'https://api1.example.com',
        'https://api2.example.com',
        'https://api3.example.com',
      ],
      connectionConfigUrl: 'https://config.example.com',
      endpointStoreKey: 'test_key',
    );

    setUp(() {
      mockAppConfigService = MockAppConfigService();
      interceptor = EndpointFallbackInterceptor(mockAppConfigService);

      when(() => mockAppConfigService.defaultEndpoint)
          .thenReturn('https://api1.example.com');
      when(() => mockAppConfigService.config).thenReturn(testConfig);
      when(() => mockAppConfigService.setDefaultEndpoint(any()))
          .thenAnswer((_) async {});
    });

    group('onRequest', () {
      test('replaces baseUrl with current defaultEndpoint for relative paths', () {
        when(() => mockAppConfigService.defaultEndpoint)
            .thenReturn('https://api1.example.com');

        final options = RequestOptions(path: '/v1/users');
        final handler = _MockRequestInterceptorHandler();

        interceptor.onRequest(options, handler);

        expect(handler.nextCalled, isTrue);
        expect(handler.lastOptions?.baseUrl, 'https://api1.example.com');
      });

      test('rejects the request when the build has no API endpoint', () {
        when(() => mockAppConfigService.defaultEndpoint).thenReturn('');

        final options = RequestOptions(path: '/v1/users');
        final handler = _MockRequestInterceptorHandler();

        interceptor.onRequest(options, handler);

        expect(handler.nextCalled, isFalse);
        expect(handler.rejectedWith?.type, DioExceptionType.connectionError);
        expect(handler.rejectedWith?.message, contains('api_endpoints'));
      });

      test('replaces host in absolute URL paths', () {
        when(() => mockAppConfigService.defaultEndpoint)
            .thenReturn('https://api2.example.com');

        final options = RequestOptions(
          path: 'https://old.example.com/v1/users',
        );
        final handler = _MockRequestInterceptorHandler();

        interceptor.onRequest(options, handler);

        expect(handler.nextCalled, isTrue);
        expect(handler.lastOptions?.path, contains('api2.example.com'));
        expect(handler.lastOptions?.path, isNot(contains('old.example.com')));
      });

      test('assigns unique request ID to each request', () {
        final options1 = RequestOptions(path: '/v1/users');
        final options2 = RequestOptions(path: '/v1/users');
        final handler1 = _MockRequestInterceptorHandler();
        final handler2 = _MockRequestInterceptorHandler();

        interceptor.onRequest(options1, handler1);
        interceptor.onRequest(options2, handler2);

        final requestId1 = handler1.lastOptions?.extra['_endpoint_fallback_request_id'];
        final requestId2 = handler2.lastOptions?.extra['_endpoint_fallback_request_id'];

        expect(requestId1, isNotNull);
        expect(requestId2, isNotNull);
        expect(requestId1, isNot(requestId2));
      });

      test('preserves existing request ID', () {
        const existingId = 'existing_request_id';
        final options = RequestOptions(
          path: '/v1/users',
          extra: {'_endpoint_fallback_request_id': existingId},
        );
        final handler = _MockRequestInterceptorHandler();

        interceptor.onRequest(options, handler);

        expect(
          handler.lastOptions?.extra['_endpoint_fallback_request_id'],
          existingId,
        );
      });
    });

    group('onError', () {
      test('skips 401 errors (handled by AuthInterceptor)', () {
        final options = RequestOptions(
          path: 'https://api1.example.com/v1/users',
          extra: {'_endpoint_fallback_request_id': 'test_id'},
        );
        final response = Response(
          requestOptions: options,
          statusCode: 401,
        );
        final error = DioException(
          requestOptions: options,
          response: response,
          type: DioExceptionType.badResponse,
        );
        final handler = _MockErrorInterceptorHandler();

        interceptor.onError(error, handler);

        expect(handler.nextCalled, isTrue);
        verifyNever(() => mockAppConfigService.setDefaultEndpoint(any()));
      });

      test('switches to next endpoint on a 5xx answer', () {
        when(() => mockAppConfigService.defaultEndpoint)
            .thenReturn('https://api1.example.com');

        final options = RequestOptions(
          path: 'https://api1.example.com/v1/users',
          extra: {'_endpoint_fallback_request_id': 'test_id'},
        );
        final response = Response(
          requestOptions: options,
          statusCode: 500,
        );
        final error = DioException(
          requestOptions: options,
          response: response,
          type: DioExceptionType.badResponse,
        );
        final handler = _MockErrorInterceptorHandler();

        interceptor.onError(error, handler);

        verify(() => mockAppConfigService.setDefaultEndpoint('https://api2.example.com'))
            .called(1);
      });

      for (final statusCode in [400, 403, 404, 409, 422, 429]) {
        test('passes a $statusCode answer on without trying another endpoint', () {
          final options = RequestOptions(
            path: 'https://api1.example.com/v1/code/redeem',
            method: 'POST',
            extra: {'_endpoint_fallback_request_id': 'refused_$statusCode'},
          );
          final error = DioException(
            requestOptions: options,
            response: Response(requestOptions: options, statusCode: statusCode),
            type: DioExceptionType.badResponse,
          );
          final handler = _MockErrorInterceptorHandler();

          interceptor.onError(error, handler);

          expect(handler.nextCalled, isTrue);
          expect(handler.resolveCalled, isFalse);
          verifyNever(() => mockAppConfigService.setDefaultEndpoint(any()));
        });
      }

      test('passes a cancelled request on without trying another endpoint', () {
        final options = RequestOptions(
          path: 'https://api1.example.com/v1/users',
          extra: {'_endpoint_fallback_request_id': 'cancelled_id'},
        );
        final error = DioException(
          requestOptions: options,
          type: DioExceptionType.cancel,
        );
        final handler = _MockErrorInterceptorHandler();

        interceptor.onError(error, handler);

        expect(handler.nextCalled, isTrue);
        verifyNever(() => mockAppConfigService.setDefaultEndpoint(any()));
      });

      test('a 4xx after a 5xx ends the fallback for that request', () {
        const requestId = 'server_then_refusal_id';
        final options1 = RequestOptions(
          path: 'https://api1.example.com/v1/code/redeem',
          extra: {'_endpoint_fallback_request_id': requestId},
        );
        interceptor.onError(
          DioException(
            requestOptions: options1,
            response: Response(requestOptions: options1, statusCode: 503),
            type: DioExceptionType.badResponse,
          ),
          _MockErrorInterceptorHandler(),
        );
        verify(() => mockAppConfigService.setDefaultEndpoint('https://api2.example.com'))
            .called(1);

        final options2 = RequestOptions(
          path: 'https://api2.example.com/v1/code/redeem',
          extra: {'_endpoint_fallback_request_id': requestId},
        );
        final handler2 = _MockErrorInterceptorHandler();
        interceptor.onError(
          DioException(
            requestOptions: options2,
            response: Response(requestOptions: options2, statusCode: 404),
            type: DioExceptionType.badResponse,
          ),
          handler2,
        );

        expect(handler2.nextCalled, isTrue);
        verifyNever(() => mockAppConfigService.setDefaultEndpoint('https://api3.example.com'));
      });

      test('tracks tried endpoints per request', () {
        when(() => mockAppConfigService.defaultEndpoint)
            .thenReturn('https://api1.example.com');

        const requestId = 'test_request_id';
        final options = RequestOptions(
          path: 'https://api1.example.com/v1/users',
          extra: {'_endpoint_fallback_request_id': requestId},
        );
        final response = Response(
          requestOptions: options,
          statusCode: 500,
        );
        final error = DioException(
          requestOptions: options,
          response: response,
          type: DioExceptionType.badResponse,
        );
        final handler = _MockErrorInterceptorHandler();

        // First error - should try api2
        interceptor.onError(error, handler);
        verify(() => mockAppConfigService.setDefaultEndpoint('https://api2.example.com'))
            .called(1);

        // Second error with same request ID - should try api3
        final options2 = RequestOptions(
          path: 'https://api2.example.com/v1/users',
          extra: {'_endpoint_fallback_request_id': requestId},
        );
        final error2 = DioException(
          requestOptions: options2,
          response: Response(requestOptions: options2, statusCode: 500),
          type: DioExceptionType.badResponse,
        );
        final handler2 = _MockErrorInterceptorHandler();

        interceptor.onError(error2, handler2);
        verify(() => mockAppConfigService.setDefaultEndpoint('https://api3.example.com'))
            .called(1);
      });

      test('gives up when all endpoints exhausted', () {
        when(() => mockAppConfigService.defaultEndpoint)
            .thenReturn('https://api1.example.com');

        const requestId = 'exhausted_request_id';

        // Exhaust all endpoints
        for (var i = 0; i < testConfig.apiEndpoints.length; i++) {
          final endpoint = testConfig.apiEndpoints[i];
          final options = RequestOptions(
            path: '$endpoint/v1/users',
            extra: {'_endpoint_fallback_request_id': requestId},
          );
          final error = DioException(
            requestOptions: options,
            response: Response(requestOptions: options, statusCode: 500),
            type: DioExceptionType.badResponse,
          );
          final handler = _MockErrorInterceptorHandler();

          interceptor.onError(error, handler);

          if (i == testConfig.apiEndpoints.length - 1) {
            // Last endpoint - should give up
            expect(handler.nextCalled, isTrue);
          }
        }
      });

      test('handles connection errors', () {
        when(() => mockAppConfigService.defaultEndpoint)
            .thenReturn('https://api1.example.com');

        final options = RequestOptions(
          path: 'https://api1.example.com/v1/users',
          extra: {'_endpoint_fallback_request_id': 'connection_error_id'},
        );
        final error = DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          message: 'Connection refused',
        );
        final handler = _MockErrorInterceptorHandler();

        interceptor.onError(error, handler);

        // Should still try next endpoint on connection errors
        verify(() => mockAppConfigService.setDefaultEndpoint('https://api2.example.com'))
            .called(1);
      });

      test('handles timeout errors', () {
        when(() => mockAppConfigService.defaultEndpoint)
            .thenReturn('https://api1.example.com');

        final options = RequestOptions(
          path: 'https://api1.example.com/v1/users',
          extra: {'_endpoint_fallback_request_id': 'timeout_error_id'},
        );
        final error = DioException(
          requestOptions: options,
          type: DioExceptionType.connectionTimeout,
        );
        final handler = _MockErrorInterceptorHandler();

        interceptor.onError(error, handler);

        verify(() => mockAppConfigService.setDefaultEndpoint('https://api2.example.com'))
            .called(1);
      });

      test('cleans up tracking on 401 (auth will handle)', () {
        const requestId = 'auth_request_id';

        // First, record some tried endpoints
        final options1 = RequestOptions(
          path: 'https://api1.example.com/v1/users',
          extra: {'_endpoint_fallback_request_id': requestId},
        );
        final error1 = DioException(
          requestOptions: options1,
          response: Response(requestOptions: options1, statusCode: 500),
          type: DioExceptionType.badResponse,
        );
        interceptor.onError(error1, _MockErrorInterceptorHandler());

        // Then get 401 - should clean up tracking
        final options2 = RequestOptions(
          path: 'https://api2.example.com/v1/users',
          extra: {'_endpoint_fallback_request_id': requestId},
        );
        final error2 = DioException(
          requestOptions: options2,
          response: Response(requestOptions: options2, statusCode: 401),
          type: DioExceptionType.badResponse,
        );
        interceptor.onError(error2, _MockErrorInterceptorHandler());

        // Now if we get another error with same request ID, it should start fresh
        // (This tests internal state, verifying tracking was cleaned)
        final options3 = RequestOptions(
          path: 'https://api1.example.com/v1/users',
          extra: {'_endpoint_fallback_request_id': requestId},
        );
        final error3 = DioException(
          requestOptions: options3,
          response: Response(requestOptions: options3, statusCode: 500),
          type: DioExceptionType.badResponse,
        );
        final handler3 = _MockErrorInterceptorHandler();
        interceptor.onError(error3, handler3);

        // Should try api2 again since tracking was reset
        verify(() => mockAppConfigService.setDefaultEndpoint('https://api2.example.com'))
            .called(2); // Once initially, once after reset
      });
    });

    group('isServerUnreachable', () {
      final options = RequestOptions(path: 'https://api1.example.com/v1/users');

      DioException answered(int statusCode) => DioException(
            requestOptions: options,
            response: Response(requestOptions: options, statusCode: statusCode),
            type: DioExceptionType.badResponse,
          );

      test('is true without an HTTP answer', () {
        for (final type in [
          DioExceptionType.connectionTimeout,
          DioExceptionType.sendTimeout,
          DioExceptionType.receiveTimeout,
          DioExceptionType.connectionError,
          DioExceptionType.badCertificate,
        ]) {
          expect(
            EndpointFallbackInterceptor.isServerUnreachable(
              DioException(requestOptions: options, type: type),
            ),
            isTrue,
            reason: '$type',
          );
        }
      });

      test('is true for a 5xx answer', () {
        for (final statusCode in [500, 502, 503, 504]) {
          expect(EndpointFallbackInterceptor.isServerUnreachable(answered(statusCode)), isTrue);
        }
      });

      test('is false for a 4xx answer and for a cancelled request', () {
        for (final statusCode in [400, 401, 404, 409, 429]) {
          expect(EndpointFallbackInterceptor.isServerUnreachable(answered(statusCode)), isFalse);
        }
        expect(
          EndpointFallbackInterceptor.isServerUnreachable(
            DioException(requestOptions: options, type: DioExceptionType.cancel),
          ),
          isFalse,
        );
      });
    });

    group('through Dio', () {
      test('a refused redeem reaches the backend once', () async {
        final adapter = _CountingAdapter(
          statusCode: 404,
          body: '{"errors": [{"code": 15001, "detail": "not found"}]}',
        );
        final dio = Dio()
          ..httpClientAdapter = adapter
          ..interceptors.add(interceptor);

        await expectLater(
          dio.post<dynamic>('/v1/code/redeem', data: {'code': 'WRONG-CODE'}),
          throwsA(
            isA<DioException>().having((e) => e.response?.statusCode, 'statusCode', 404),
          ),
        );

        expect(adapter.requests, hasLength(1));
        expect(adapter.requests.single.uri.toString(), 'https://api1.example.com/v1/code/redeem');
        verifyNever(() => mockAppConfigService.setDefaultEndpoint(any()));
      });
    });

    group('onResponse', () {
      test('cleans up tracking on success', () {
        const requestId = 'success_request_id';

        // First, trigger an error to create tracking
        final errorOptions = RequestOptions(
          path: 'https://api1.example.com/v1/users',
          extra: {'_endpoint_fallback_request_id': requestId},
        );
        interceptor.onError(
          DioException(
            requestOptions: errorOptions,
            response: Response(requestOptions: errorOptions, statusCode: 500),
            type: DioExceptionType.badResponse,
          ),
          _MockErrorInterceptorHandler(),
        );

        // Then success response
        final successOptions = RequestOptions(
          path: 'https://api2.example.com/v1/users',
          extra: {'_endpoint_fallback_request_id': requestId},
        );
        final response = Response(
          requestOptions: successOptions,
          statusCode: 200,
          data: {'success': true},
        );
        final handler = _MockResponseInterceptorHandler();

        interceptor.onResponse(response, handler);

        expect(handler.nextCalled, isTrue);
      });
    });

    group('concurrent requests', () {
      test('tracks endpoints separately for different requests', () {
        when(() => mockAppConfigService.defaultEndpoint)
            .thenReturn('https://api1.example.com');

        // Request A fails
        final optionsA = RequestOptions(
          path: 'https://api1.example.com/v1/users',
          extra: {'_endpoint_fallback_request_id': 'request_A'},
        );
        interceptor.onError(
          DioException(
            requestOptions: optionsA,
            response: Response(requestOptions: optionsA, statusCode: 500),
            type: DioExceptionType.badResponse,
          ),
          _MockErrorInterceptorHandler(),
        );

        // Request B fails - should also try api2, not api3
        final optionsB = RequestOptions(
          path: 'https://api1.example.com/v1/posts',
          extra: {'_endpoint_fallback_request_id': 'request_B'},
        );
        final handlerB = _MockErrorInterceptorHandler();
        interceptor.onError(
          DioException(
            requestOptions: optionsB,
            response: Response(requestOptions: optionsB, statusCode: 500),
            type: DioExceptionType.badResponse,
          ),
          handlerB,
        );

        // Both should have triggered switch to api2
        verify(() => mockAppConfigService.setDefaultEndpoint('https://api2.example.com'))
            .called(2);
      });
    });
  });
}

// Mock handlers
class _MockRequestInterceptorHandler extends RequestInterceptorHandler {
  bool nextCalled = false;
  RequestOptions? lastOptions;
  DioException? rejectedWith;

  @override
  void next(RequestOptions options) {
    nextCalled = true;
    lastOptions = options;
  }

  @override
  void reject(DioException error, [bool callFollowingErrorInterceptor = false]) {
    rejectedWith = error;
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

class _MockResponseInterceptorHandler extends ResponseInterceptorHandler {
  bool nextCalled = false;

  @override
  void next(Response response) {
    nextCalled = true;
  }
}

/// Answers every request with one canned response and records the requests
class _CountingAdapter implements HttpClientAdapter {
  final int statusCode;
  final String body;
  final List<RequestOptions> requests = [];

  _CountingAdapter({required this.statusCode, required this.body});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      body,
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
