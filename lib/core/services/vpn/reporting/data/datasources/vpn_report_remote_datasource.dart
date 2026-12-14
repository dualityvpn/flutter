import 'package:duality/core/services/http/auth_http_service.dart';
import 'package:duality/core/services/vpn/reporting/data/models/client_report_model.dart';
import 'package:injectable/injectable.dart';

part 'vpn_report_remote_datasource_impl.dart';

abstract interface class VpnReportRemoteDatasource {
  Future<void> sendReport(ClientReportModel report);
}
