import 'package:dio/dio.dart';
import 'package:duality/core/services/connectivity/app_config_service.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

/// Interceptor that handles endpoint fallback on request failures.
///
/// Matches iOS EndpointFallbackInterceptor behavior:
/// - adapt(): Replaces request host with current defaultEndpoint
/// - retry(): when the server could not be reached (no HTTP answer: timeout,
///   connection, TLS) or answered 5xx, tracks tried endpoints per-request and
///   switches to the next untried endpoint. Any other answer (4xx, 401
///   included) is the backend's own verdict: it is passed on and not repeated
///   on another server, so a refused request (a wrong code, a rate limit)
///   counts once against the backend's limits. A cancelled request is passed on.
///
/// Per-request tracking prevents retry loops when multiple concurrent
/// requests are in flight.
@singleton
class EndpointFallbackInterceptor extends Interceptor {
  final AppConfigService _appConfigService;

  /// Per-request tracking - matches iOS pattern exactly.
  /// Key: unique request identifier, Value: set of tried hosts.
  final Map<String, Set<String>> _triedEndpointsPerRequest = {};

  static const String _requestIdKey = '_endpoint_fallback_request_id';

  EndpointFallbackInterceptor(this._appConfigService);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // ADAPT: Replace host with current defaultEndpoint
    final currentEndpoint = _appConfigService.defaultEndpoint;
    if (currentEndpoint.isEmpty) {
      // A build without api_endpoints has nowhere to send the
      // request: fail it here instead of sending it to a relative URL.
      debugPrint('+++ [EndpointFallback] No API endpoint in the build-time values, request not sent: ${options.path}');
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          message: 'No API endpoint: api_endpoints is absent from the build-time values',
        ),
      );
      return;
    }
    final endpointUri = Uri.parse(currentEndpoint);

    // Assign request ID if not present
    options.extra[_requestIdKey] ??= _generateRequestId(options);

    if (options.path.startsWith('http')) {
      // Absolute URL - replace host
      final uri = Uri.parse(options.path);
      final newUri = uri.replace(
        scheme: endpointUri.scheme,
        host: endpointUri.host,
        port: endpointUri.hasPort ? endpointUri.port : null,
      );
      options.path = newUri.toString();
    } else {
      // Relative path - set baseUrl
      options.baseUrl = currentEndpoint;
    }

    debugPrint('+++ [EndpointFallback] Request to: ${options.uri}');
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final requestId = err.requestOptions.extra[_requestIdKey] as String?;

    // The backend answered (4xx; a 401 goes on to AuthInterceptor) or the
    // request was cancelled: another server would answer the same, so pass it on
    if (!isServerUnreachable(err)) {
      debugPrint('+++ [EndpointFallback] ${err.response?.statusCode ?? err.type} is not a server failure, no fallback');
      if (requestId != null) {
        _triedEndpointsPerRequest.remove(requestId);
      }
      handler.next(err);
      return;
    }

    if (requestId == null) {
      handler.next(err);
      return;
    }

    // Get current host from ACTUAL REQUEST URL (matches iOS)
    final requestUrl = err.requestOptions.uri;
    final currentHost = requestUrl.host;

    debugPrint('+++ [EndpointFallback] RequestID: $requestId');
    debugPrint('+++ [EndpointFallback] Current host: $currentHost');
    debugPrint('+++ [EndpointFallback] Error: ${err.type} - ${err.message}');

    // Get or create tried set for this request
    final triedEndpoints = _triedEndpointsPerRequest[requestId] ?? <String>{};
    debugPrint('+++ [EndpointFallback] Tried endpoints BEFORE: $triedEndpoints');
    triedEndpoints.add(currentHost);
    _triedEndpointsPerRequest[requestId] = triedEndpoints;
    debugPrint('+++ [EndpointFallback] Tried endpoints AFTER: $triedEndpoints');

    // Find next untried endpoint
    final endpoints = _appConfigService.config.apiEndpoints;
    debugPrint('+++ [EndpointFallback] Available endpoints: ${endpoints.map((e) => Uri.parse(e).host).toList()}');

    String? nextEndpoint;
    for (final endpoint in endpoints) {
      final host = Uri.parse(endpoint).host;
      if (!triedEndpoints.contains(host)) {
        nextEndpoint = endpoint;
        break;
      }
    }

    if (nextEndpoint == null) {
      // All endpoints exhausted - DON'T clear tracking (matches iOS)
      debugPrint('+++ [EndpointFallback] All endpoints exhausted, giving up');
      handler.next(err);
      return;
    }

    // Switch to next endpoint
    debugPrint('+++ [EndpointFallback] Switching to endpoint: $nextEndpoint');
    _appConfigService.setDefaultEndpoint(nextEndpoint);

    // Retry the request
    _retryRequest(err.requestOptions, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    // Clean up tracking on success
    final requestId = response.requestOptions.extra[_requestIdKey] as String?;
    if (requestId != null) {
      _triedEndpointsPerRequest.remove(requestId);
    }
    handler.next(response);
  }

  Future<void> _retryRequest(
    RequestOptions options,
    ErrorInterceptorHandler handler,
  ) async {
    try {
      // Update the request with new endpoint
      final currentEndpoint = _appConfigService.defaultEndpoint;
      final endpointUri = Uri.parse(currentEndpoint);

      if (options.path.startsWith('http')) {
        final uri = Uri.parse(options.path);
        final newUri = uri.replace(
          scheme: endpointUri.scheme,
          host: endpointUri.host,
          port: endpointUri.hasPort ? endpointUri.port : null,
        );
        options.path = newUri.toString();
      } else {
        options.baseUrl = currentEndpoint;
      }

      // Create fresh Dio for retry
      final dio = Dio();
      final response = await dio.fetch(options);
      handler.resolve(response);
    } on DioException catch (e) {
      // Recursively handle errors (will try next endpoint if available)
      onError(e, handler);
    }
  }

  /// Whether [err] means the server is down or out of reach: no HTTP answer
  /// at all (timeout, connection or TLS failure), or a 5xx answer.
  @visibleForTesting
  static bool isServerUnreachable(DioException err) {
    if (err.type == DioExceptionType.cancel) {
      return false;
    }
    final statusCode = err.response?.statusCode;
    return statusCode == null || statusCode >= 500;
  }

  String _generateRequestId(RequestOptions options) {
    return '${options.method}_${options.path}_${DateTime.now().microsecondsSinceEpoch}';
  }
}
