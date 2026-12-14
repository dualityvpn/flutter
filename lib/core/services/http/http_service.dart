import 'dart:io';

import 'package:dio/dio.dart';
import 'package:duality/core/enums/request_type.dart';
import 'package:duality/core/exceptions/api_exception.dart';
import 'package:duality/core/exceptions/http_exceptions.dart';
import 'package:duality/core/services/http/non_auth_dio_provider.dart';
import 'package:duality/features/shared/data/models/api_response_error.dart';
import 'package:duality/generated/l10n.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/core/services/http/http_service_impl.dart';

abstract interface class HttpService {
  Future<Response<T>> get<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    void Function(int, int)? onReceiveProgress,
  });

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    void Function(int, int)? onSendProgress,
    void Function(int, int)? onReceiveProgress,
  });

  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    void Function(int, int)? onSendProgress,
    void Function(int, int)? onReceiveProgress,
  });

  Future<void> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  });
}
