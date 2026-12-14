part of 'vpn_error_reporting_service.dart';

@LazySingleton(as: VpnErrorReportingService)
class VpnErrorReportingServiceImpl implements VpnErrorReportingService {
  final VpnReportRemoteDatasource _reportRemoteDatasource;
  final LoggerService _loggerService;

  VpnErrorReportingServiceImpl(
    this._reportRemoteDatasource,
    this._loggerService,
  );

  @override
  Future<void> sendConnectionError({
    required String configId,
    required String description,
  }) async {
    try {
      final report = ClientReportModel.create(
        configId: configId,
        description: description,
      );

      await _reportRemoteDatasource.sendReport(report);
    } catch (e, s) {
      // Log error but don't throw - reporting errors shouldn't block main flow
      _loggerService.handle(
        e,
        stackTrace: s,
      );
    }
  }
}
