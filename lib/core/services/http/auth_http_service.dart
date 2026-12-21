import 'dart:io';

import 'package:dio/dio.dart';
import 'package:duality/core/enums/request_type.dart';
import 'package:duality/core/exceptions/api_exception.dart';
import 'package:duality/core/exceptions/http_exceptions.dart';
import 'package:duality/core/services/http/auth_dio_provider.dart';
import 'package:duality/core/services/http/http_service.dart';
import 'package:duality/features/shared/data/models/api_response_error.dart';
import 'package:duality/generated/l10n.dart';
import 'package:injectable/injectable.dart';

/// HTTP service for authenticated requests.
///
/// Uses AuthDioProvider which includes both EndpointFallbackInterceptor
/// and AuthInterceptor. All retry logic (endpoint fallback and token refresh)
/// is now handled by the interceptors.
@lazySingleton
class AuthHttpService implements HttpService {
  final AuthDioProvider _dioProvider;

  AuthHttpService(this._dioProvider);

  @override
  Future<Response<T>> get<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    void Function(int, int)? onReceiveProgress,
  }) async => await _errorHandler(
    type: RequestType.get,
    path: path,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
    onReceiveProgress: onReceiveProgress,
  );

  @override
  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    void Function(int, int)? onSendProgress,
    void Function(int, int)? onReceiveProgress,
  }) async => await _errorHandler(
    type: RequestType.post,
    path: path,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
    onReceiveProgress: onReceiveProgress,
    onSendProgress: onSendProgress,
  );

  @override
  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    void Function(int, int)? onSendProgress,
    void Function(int, int)? onReceiveProgress,
  }) async => await _errorHandler(
    type: RequestType.patch,
    path: path,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
    onSendProgress: onSendProgress,
    onReceiveProgress: onReceiveProgress,
  );

  @override
  Future<void> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async => await _errorHandler(
    type: RequestType.delete,
    path: path,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
  );

  Future<Response<T>> _errorHandler<T>({
    required RequestType type,
    required String path,
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    void Function(int, int)? onReceiveProgress,
    void Function(int, int)? onSendProgress,
  }) async {
    final dio = _dioProvider.dio;
    try {
      switch (type) {
        case RequestType.get:
          return await dio.get(
            path,
            data: data,
            queryParameters: queryParameters,
            options: options,
            cancelToken: cancelToken,
            onReceiveProgress: onReceiveProgress,
          );
        case RequestType.post:
          return await dio.post(
            path,
            data: data,
            queryParameters: queryParameters,
            options: options,
            cancelToken: cancelToken,
            onSendProgress: onSendProgress,
            onReceiveProgress: onReceiveProgress,
          );
        case RequestType.patch:
          return await dio.patch(
            path,
            data: data,
            queryParameters: queryParameters,
            options: options,
            cancelToken: cancelToken,
            onSendProgress: onSendProgress,
            onReceiveProgress: onReceiveProgress,
          );
        case RequestType.delete:
          return await dio.delete(
            path,
            data: data,
            queryParameters: queryParameters,
            options: options,
            cancelToken: cancelToken,
          );
      }
    } on SocketException catch (_) {
      throw ConnectionErrorException();
    } on FormatException catch (e) {
      throw BadResponseFormatException(message: 'Bad response format $e');
    } on DioException catch (e) {
      final response = e.response;
      if (response == null) {
        rethrow;
      }
      if (response.statusCode == HttpStatus.tooManyRequests) {
        throw TooManyRequestsHttpException();
      }
      ApiResponseError? error;
      if (response.data is Map<String, dynamic>) {
        try {
          final errors = response.data['errors'] as List;
          error = ApiResponseError.fromJson(errors.first);
        } catch (_) {}
      }
      if (error == null) {
        throw HttpMethodException(
          message: response.data,
          statusCode: response.statusCode,
        );
      } else {
        throw ApiException(
          error.detail ?? error.title,
          code: error.code,
          title: error.title,
          id: error.id,
          detail: error.detail,
        );
      }
    } on UnauthorizedHttpException {
      rethrow;
    } catch (e, s) {
      throw UncaughtHttpException(
        message: S.current.networkErrorUnknown,
        stackTrace: s,
      );
    }
  }
}
