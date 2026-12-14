import 'package:dio/dio.dart';
import 'package:duality/core/constants/duration_constants.dart';
import 'package:duality/core/interceptors/talker_dio_logger.dart';
import 'package:duality/core/services/http/endpoint_fallback_interceptor.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

/// Dio provider with endpoint fallback but NO authentication.
///
/// Matches iOS nonAuthNetworkManager - used for:
/// - Login
/// - Sign up
/// - Token refresh
/// - Other auth-related endpoints
@lazySingleton
class NonAuthDioProvider {
  final TalkerInerceptor _talkerInerceptor;
  final EndpointFallbackInterceptor _endpointFallbackInterceptor;

  late final Dio _dio;

  NonAuthDioProvider(
    this._talkerInerceptor,
    this._endpointFallbackInterceptor,
  ) {
    _dio = Dio(
      BaseOptions(
        connectTimeout: DurationConstants.connectTimeout,
        receiveTimeout: DurationConstants.receiveTimeout,
        sendTimeout: DurationConstants.sendTimeout,
        contentType: Headers.jsonContentType,
        headers: {
          'accept': 'application/json, text/plain, */*',
          'User-Agent': 'unknown',
        },
      ),
    )..interceptors.addAll([
        if (appFlavor == 'dev') _talkerInerceptor,
        _endpointFallbackInterceptor,
      ]);
  }

  Dio get dio => _dio;
}
