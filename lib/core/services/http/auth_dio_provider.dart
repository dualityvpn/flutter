import 'package:dio/dio.dart';
import 'package:duality/core/constants/duration_constants.dart';
import 'package:duality/core/interceptors/talker_dio_logger.dart';
import 'package:duality/core/services/http/auth_interceptor.dart';
import 'package:duality/core/services/http/endpoint_fallback_interceptor.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

/// Dio provider with BOTH endpoint fallback and authentication interceptors.
///
/// Matches iOS networkManager - used for:
/// - All authenticated API calls (profile, servers, routing, etc.)
///
/// Interceptor order is critical:
/// 1. EndpointFallbackInterceptor - replaces host, retries on another host when the server is unreachable or answers 5xx
/// 2. AuthInterceptor - adds token, handles 401 refresh
@lazySingleton
class AuthDioProvider {
  final TalkerInerceptor _talkerInerceptor;
  final EndpointFallbackInterceptor _endpointFallbackInterceptor;
  final AuthInterceptor _authInterceptor;

  late final Dio _dio;

  AuthDioProvider(
    this._talkerInerceptor,
    this._endpointFallbackInterceptor,
    this._authInterceptor,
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
        _endpointFallbackInterceptor, // FIRST: Endpoint fallback
        _authInterceptor, // SECOND: Auth (adds token, handles 401)
      ]);
  }

  Dio get dio => _dio;
}
