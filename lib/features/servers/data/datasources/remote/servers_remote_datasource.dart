import 'package:dio/dio.dart';
import 'package:duality/core/constants/api_routes.dart';
import 'package:duality/core/services/http/auth_http_service.dart';
import 'package:duality/features/servers/data/models/remote_vpn_server.dart';
import 'package:duality/features/shared/data/models/api_response.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/features/servers/data/datasources/remote/servers_remote_datasource_impl.dart';

abstract interface class ServersRemoteDatasource {
  Future<List<RemoteVpnServer>> list();
}
