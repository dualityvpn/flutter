import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/vpn/reporting/data/datasources/vpn_report_remote_datasource.dart';
import 'package:duality/core/services/vpn/reporting/data/models/client_report_model.dart';
import 'package:injectable/injectable.dart';

part 'vpn_error_reporting_service_impl.dart';

/// Service for reporting VPN connection errors to the backend.
///
/// When VPN connection validation fails, this service sends detailed
/// error reports to help diagnose issues.
abstract interface class VpnErrorReportingService {
  /// Sends a connection error report to the backend.
  ///
  /// [configId] - The ID of the VPN configuration that failed
  /// [description] - Description of the error that occurred
  Future<void> sendConnectionError({
    required String configId,
    required String description,
  });
}
