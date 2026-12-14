import 'dart:convert';

import 'package:duality/core/constants/local_storage_keys.dart';
import 'package:duality/features/servers/data/models/remote_vpn_server.dart';
import 'package:duality/features/service_plan/data/models/config_request.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'package:duality/features/servers/data/datasources/local/servers_local_datasource_impl.dart';

abstract interface class ServersLocalDatasource {
  Future<ConfigRequest?> getConfigRequest();

  Future<void> saveConfigRequest(ConfigRequest configRequest);

  Future<RemoteVpnServer?> getServer();

  Future<void> saveServer(RemoteVpnServer server);

  Future<void> delete();
}
