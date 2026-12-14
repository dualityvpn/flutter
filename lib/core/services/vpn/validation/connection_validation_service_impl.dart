part of 'connection_validation_service.dart';

@LazySingleton(as: ConnectionValidationService)
class ConnectionValidationServiceImpl implements ConnectionValidationService {
  final TouchRemoteDatasource _touchRemoteDatasource;
  final LoggerService _loggerService;

  ConnectionValidationServiceImpl(
    this._touchRemoteDatasource,
    this._loggerService,
  );

  @override
  Future<void> validateConnection({
    required Duration timeout,
    String? configId,
  }) async {
    try {
      // Call the touch endpoint with timeout
      // The touch endpoint is /v1/client/connection/touch
      // TouchRemoteDatasource.getTouchInfo() calls this endpoint
      await _touchRemoteDatasource.getTouchInfo(configId: configId).timeout(
        timeout,
        onTimeout: () {
          throw ConnectionValidationException(
            'Touch validation timed out after ${timeout.inSeconds}s',
          );
        },
      );
    } catch (e) {
      _loggerService.handle(
        ConnectionValidationException(
          'Touch validation failed: $e',
        ),
      );
      rethrow;
    }
  }
}
