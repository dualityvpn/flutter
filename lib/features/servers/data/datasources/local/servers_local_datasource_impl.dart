part of 'package:duality/features/servers/data/datasources/local/servers_local_datasource.dart';

@LazySingleton(as: ServersLocalDatasource)
class ServersLocalDatasourceImpl implements ServersLocalDatasource {
  final SharedPreferencesAsync _sharedPreferences;

  ServersLocalDatasourceImpl(this._sharedPreferences);

  @override
  Future<void> delete() async {
    await _sharedPreferences.remove(LocalStorageKeys.configRequest);
    await _sharedPreferences.remove(LocalStorageKeys.server);
  }

  @override
  Future<ConfigRequest?> getConfigRequest() async {
    final String? json = await _sharedPreferences.getString(LocalStorageKeys.configRequest);
    if (json?.isEmpty ?? true) {
      return null;
    }
    return ConfigRequest.fromJson(jsonDecode(json!));
  }

  @override
  Future<void> saveConfigRequest(ConfigRequest configRequest) async => await _sharedPreferences.setString(
    LocalStorageKeys.configRequest,
    jsonEncode(configRequest.toJson()),
  );

  @override
  Future<RemoteVpnServer?> getServer() async {
    final String? json = await _sharedPreferences.getString(LocalStorageKeys.server);
    if (json?.isEmpty ?? true) {
      return null;
    }
    return RemoteVpnServer.fromJson(jsonDecode(json!));
  }

  @override
  Future<void> saveServer(RemoteVpnServer server) async => await _sharedPreferences.setString(
    LocalStorageKeys.server,
    jsonEncode(server.toJson()),
  );
}
