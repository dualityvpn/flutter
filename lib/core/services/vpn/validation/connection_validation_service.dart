import 'package:duality/core/exceptions/vpn_exceptions.dart';
import 'package:duality/core/services/location/data/datasources/remote/touch_remote_datasource.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:injectable/injectable.dart';

part 'connection_validation_service_impl.dart';

/// Service for validating VPN connections using the touch endpoint.
///
/// After a VPN connection is established at the OS level, this service
/// validates that the connection is actually working by making an HTTP
/// request through the tunnel.
abstract interface class ConnectionValidationService {
  /// Validates the VPN connection by calling the touch endpoint.
  ///
  /// This method makes a GET request to /v1/client/connection/touch
  /// through the VPN tunnel to verify that traffic can flow.
  ///
  /// [configId] is an optional configuration ID for connection tracing.
  ///
  /// Throws [ConnectionValidationException] if the validation fails
  /// or times out.
  Future<void> validateConnection({
    required Duration timeout,
    String? configId,
  });
}
