import 'dart:async';

import 'package:dio/dio.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/services/client_info/client_info.dart';
import 'package:duality/features/application/data/datasources/app_inner_datasource.dart';
import 'package:duality/features/application/presentation/bloc/app_bloc.dart';
import 'package:duality/features/auth/data/datasources/local/auth_local_datasource.dart';
import 'package:duality/features/auth/domain/repositories/auth_repository.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

/// Interceptor that handles authentication token injection and 401 refresh.
///
/// Matches iOS JWTAuthenticator behavior:
/// - adapt(): Adds Bearer token + client info headers
/// - retry(): On 401 only, refreshes token and retries request once
///
/// Uses Completer to coordinate concurrent refresh attempts.
@singleton
class AuthInterceptor extends Interceptor {
  final AuthLocalDatasource _authLocalDatasource;
  final AuthRepository _authRepository;
  final AppInnerDatasource _appInnerDatasource;
  final ClientInfoService _clientInfoService;

  Completer<bool>? _refreshCompleter;
  bool _isDeauthorized = false;

  static const String _authRetryKey = '_auth_retry_attempted';

  AuthInterceptor(
    this._authLocalDatasource,
    this._authRepository,
    this._appInnerDatasource,
    this._clientInfoService,
  );

  bool get isDeauthorized => _isDeauthorized;

  void resetDeauthorizedState() => _isDeauthorized = false;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // ADAPT: Add Bearer token + client headers
    try {
      final accessToken = (await _authLocalDatasource.getTokenModel()).accessToken;
      options.headers['Authorization'] = 'Bearer $accessToken';

      // Add client info headers
      options.headers['X-Duality-Client-Version'] = _clientInfoService.versionWithBuild;
      options.headers['X-Duality-Client-Fingerprint'] = _clientInfoService.fingerprint;
    } catch (_) {
      // No token available - proceed without auth header
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    // Only handle 401 Unauthorized
    if (err.response?.statusCode != 401) {
      handler.next(err);
      return;
    }

    debugPrint('+++ [AuthInterceptor] 401 received for ${err.requestOptions.uri}');

    // Check if already retried
    final alreadyRetried = err.requestOptions.extra[_authRetryKey] as bool? ?? false;
    if (alreadyRetried || _isDeauthorized) {
      debugPrint('+++ [AuthInterceptor] Already retried or deauthorized, passing through');
      handler.next(err);
      return;
    }

    // Attempt token refresh (coordinate concurrent requests)
    final refreshSuccess = await _attemptRefresh();

    if (!refreshSuccess) {
      debugPrint('+++ [AuthInterceptor] Refresh failed, passing error through');
      handler.next(err);
      return;
    }

    debugPrint('+++ [AuthInterceptor] Refresh succeeded, retrying request');

    // Retry with new token
    try {
      final accessToken = (await _authLocalDatasource.getTokenModel()).accessToken;
      final newOptions = err.requestOptions.copyWith(
        extra: {...err.requestOptions.extra, _authRetryKey: true},
      );
      newOptions.headers['Authorization'] = 'Bearer $accessToken';

      final dio = Dio();
      final response = await dio.fetch(newOptions);
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  Future<bool> _attemptRefresh() async {
    // If refresh already in progress, wait for it
    if (_refreshCompleter != null) {
      debugPrint('+++ [AuthInterceptor] Refresh already in progress, waiting...');
      return _refreshCompleter!.future;
    }

    _refreshCompleter = Completer<bool>();
    debugPrint('+++ [AuthInterceptor] Starting token refresh');

    try {
      await _authRepository.refresh();
      debugPrint('+++ [AuthInterceptor] Token refresh completed successfully');
      _refreshCompleter?.complete(true);
      return true;
    } on MessageFailure catch (f) {
      // Check if it's empty storage or actual failure
      final bool isEmptyStorage = f.message == S.current.errorsEmptySecureStorage;

      if (!isEmptyStorage) {
        // Real refresh failure - deauthorize user
        debugPrint('+++ [AuthInterceptor] Refresh failed: ${f.message}');
        await _deauthorizeUser();
      }

      _refreshCompleter?.complete(false);
      return false;
    } on Failure {
      // Other failures - deauthorize user
      debugPrint('+++ [AuthInterceptor] Refresh failed with Failure');
      await _deauthorizeUser();
      _refreshCompleter?.complete(false);
      return false;
    } catch (e) {
      debugPrint('+++ [AuthInterceptor] Refresh failed with exception: $e');
      await _deauthorizeUser();
      _refreshCompleter?.complete(false);
      return false;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<void> _deauthorizeUser() async {
    if (_isDeauthorized) return; // Already deauthorized, skip

    _isDeauthorized = true;
    debugPrint('+++ [AuthInterceptor] Deauthorizing user');

    try {
      await _authLocalDatasource.deleteTokenModel();
      _appInnerDatasource.appStream.add(
        const AppEvent.switchNavigation(AppRoutes.loginByEmail),
      );
    } catch (_) {
      // Ignore errors during cleanup
    }
  }
}
