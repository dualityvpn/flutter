import 'dart:async';

import 'package:dio/dio.dart';
import 'package:duality/core/services/client_info/client_info.dart';
import 'package:duality/core/services/http/auth_interceptor.dart';
import 'package:duality/features/application/data/datasources/app_inner_datasource.dart';
import 'package:duality/features/application/presentation/bloc/app_bloc.dart';
import 'package:duality/features/auth/data/datasources/local/auth_local_datasource.dart';
import 'package:duality/features/auth/data/models/token_model.dart';
import 'package:duality/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthLocalDatasource extends Mock implements AuthLocalDatasource {}

class MockAuthRepository extends Mock implements AuthRepository {}

class MockAppInnerDatasource extends Mock implements AppInnerDatasource {}

class MockClientInfoService extends Mock implements ClientInfoService {}

class MockStreamController extends Mock implements StreamController<AppEvent> {}

void main() {
  group('AuthInterceptor', () {
    late MockAuthLocalDatasource mockLocalDatasource;
    late MockAuthRepository mockAuthRepository;
    late MockAppInnerDatasource mockAppInnerDatasource;
    late MockClientInfoService mockClientInfoService;
    late AuthInterceptor interceptor;

    final testToken = TokenModel(
      accessToken: 'test_access_token',
      refreshToken: 'test_refresh_token',
      requireChallenge: false,
    );

    final newToken = TokenModel(
      accessToken: 'new_access_token',
      refreshToken: 'new_refresh_token',
      requireChallenge: false,
    );

    late StreamController<AppEvent> mockStreamController;

    setUp(() {
      mockLocalDatasource = MockAuthLocalDatasource();
      mockAuthRepository = MockAuthRepository();
      mockAppInnerDatasource = MockAppInnerDatasource();
      mockClientInfoService = MockClientInfoService();
      mockStreamController = StreamController<AppEvent>.broadcast();

      when(() => mockLocalDatasource.getTokenModel())
          .thenAnswer((_) async => testToken);
      when(() => mockLocalDatasource.deleteTokenModel())
          .thenAnswer((_) async {});
      when(() => mockClientInfoService.versionWithBuild).thenReturn('1.0.0+1');
      when(() => mockClientInfoService.fingerprint).thenReturn('test_fingerprint');
      when(() => mockAppInnerDatasource.appStream).thenReturn(mockStreamController);

      interceptor = AuthInterceptor(
        mockLocalDatasource,
        mockAuthRepository,
        mockAppInnerDatasource,
        mockClientInfoService,
      );
    });

    tearDown(() {
      mockStreamController.close();
    });

    group('onRequest', () {
      test('adds Authorization header with Bearer token', () async {
        final options = RequestOptions(path: '/v1/users');
        final handler = _MockRequestInterceptorHandler();

        await interceptor.onRequest(options, handler);

        expect(handler.nextCalled, isTrue);
        expect(
          handler.lastOptions?.headers['Authorization'],
          'Bearer ${testToken.accessToken}',
        );
      });

      test('adds client version header', () async {
        final options = RequestOptions(path: '/v1/users');
        final handler = _MockRequestInterceptorHandler();

        await interceptor.onRequest(options, handler);

        expect(
          handler.lastOptions?.headers['X-Duality-Client-Version'],
          '1.0.0+1',
        );
      });

      test('adds client fingerprint header', () async {
        final options = RequestOptions(path: '/v1/users');
        final handler = _MockRequestInterceptorHandler();

        await interceptor.onRequest(options, handler);

        expect(
          handler.lastOptions?.headers['X-Duality-Client-Fingerprint'],
          'test_fingerprint',
        );
      });

      test('proceeds without auth header when no token available', () async {
        when(() => mockLocalDatasource.getTokenModel())
            .thenThrow(Exception('No token'));

        final options = RequestOptions(path: '/v1/users');
        final handler = _MockRequestInterceptorHandler();

        await interceptor.onRequest(options, handler);

        expect(handler.nextCalled, isTrue);
        expect(handler.lastOptions?.headers['Authorization'], isNull);
      });
    });

    group('onError', () {
      test('passes through non-401 errors', () async {
        final options = RequestOptions(path: '/v1/users');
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

        await interceptor.onError(error, handler);

        expect(handler.nextCalled, isTrue);
        verifyNever(() => mockAuthRepository.refresh());
      });

      test('attempts token refresh on 401 error', () async {
        when(() => mockAuthRepository.refresh()).thenAnswer((_) async => newToken);
        when(() => mockLocalDatasource.getTokenModel())
            .thenAnswer((_) async => newToken);

        final options = RequestOptions(path: '/v1/users');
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

        await interceptor.onError(error, handler);

        verify(() => mockAuthRepository.refresh()).called(1);
      });

      test('does not retry if already retried', () async {
        final options = RequestOptions(
          path: '/v1/users',
          extra: {'_auth_retry_attempted': true},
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

        await interceptor.onError(error, handler);

        expect(handler.nextCalled, isTrue);
        verifyNever(() => mockAuthRepository.refresh());
      });

      test('does not retry if already deauthorized', () async {
        // First, cause deauthorization
        when(() => mockAuthRepository.refresh())
            .thenThrow(Exception('Refresh failed'));

        final options1 = RequestOptions(path: '/v1/users');
        await interceptor.onError(
          DioException(
            requestOptions: options1,
            response: Response(requestOptions: options1, statusCode: 401),
            type: DioExceptionType.badResponse,
          ),
          _MockErrorInterceptorHandler(),
        );

        expect(interceptor.isDeauthorized, isTrue);

        // Second 401 should not attempt refresh
        final options2 = RequestOptions(path: '/v1/posts');
        final handler2 = _MockErrorInterceptorHandler();
        await interceptor.onError(
          DioException(
            requestOptions: options2,
            response: Response(requestOptions: options2, statusCode: 401),
            type: DioExceptionType.badResponse,
          ),
          handler2,
        );

        expect(handler2.nextCalled, isTrue);
        // refresh() should only have been called once
        verify(() => mockAuthRepository.refresh()).called(1);
      });

      test('deauthorizes user when refresh fails', () async {
        when(() => mockAuthRepository.refresh())
            .thenThrow(Exception('Refresh failed'));

        final options = RequestOptions(path: '/v1/users');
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

        await interceptor.onError(error, handler);

        expect(interceptor.isDeauthorized, isTrue);
        verify(() => mockLocalDatasource.deleteTokenModel()).called(1);
      });

      test('coordinates concurrent refresh attempts', () async {
        final refreshCompleter = Completer<TokenModel>();
        when(() => mockAuthRepository.refresh())
            .thenAnswer((_) => refreshCompleter.future);
        when(() => mockLocalDatasource.getTokenModel())
            .thenAnswer((_) async => newToken);

        final options1 = RequestOptions(path: '/v1/users');
        final options2 = RequestOptions(path: '/v1/posts');

        final error1 = DioException(
          requestOptions: options1,
          response: Response(requestOptions: options1, statusCode: 401),
          type: DioExceptionType.badResponse,
        );
        final error2 = DioException(
          requestOptions: options2,
          response: Response(requestOptions: options2, statusCode: 401),
          type: DioExceptionType.badResponse,
        );

        final handler1 = _MockErrorInterceptorHandler();
        final handler2 = _MockErrorInterceptorHandler();

        // Start both error handlers concurrently
        final future1 = interceptor.onError(error1, handler1);
        final future2 = interceptor.onError(error2, handler2);

        // Complete the refresh
        refreshCompleter.complete(newToken);

        await Future.wait([future1, future2]);

        // Refresh should only be called once
        verify(() => mockAuthRepository.refresh()).called(1);
      });
    });

    group('resetDeauthorizedState', () {
      test('resets deauthorized flag', () async {
        // First, cause deauthorization
        when(() => mockAuthRepository.refresh())
            .thenThrow(Exception('Refresh failed'));

        final options = RequestOptions(path: '/v1/users');
        await interceptor.onError(
          DioException(
            requestOptions: options,
            response: Response(requestOptions: options, statusCode: 401),
            type: DioExceptionType.badResponse,
          ),
          _MockErrorInterceptorHandler(),
        );

        expect(interceptor.isDeauthorized, isTrue);

        interceptor.resetDeauthorizedState();

        expect(interceptor.isDeauthorized, isFalse);
      });
    });
  });
}

// Mock handlers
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
