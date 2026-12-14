part of 'vpn_report_remote_datasource.dart';

@LazySingleton(as: VpnReportRemoteDatasource)
class VpnReportRemoteDatasourceImpl implements VpnReportRemoteDatasource {
  final AuthHttpService _authHttpService;

  VpnReportRemoteDatasourceImpl(this._authHttpService);

  @override
  Future<void> sendReport(ClientReportModel report) async {
    await _authHttpService.post(
      '/v1/client/connection/report',
      data: report.toJson(),
    );
  }
}
