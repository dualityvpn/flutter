part of 'package:duality/features/servers/data/datasources/remote/servers_remote_datasource.dart';

@LazySingleton(as: ServersRemoteDatasource)
class ServersRemoteDatasourceImpl implements ServersRemoteDatasource {
  final AuthHttpService _authHttpService;
  ServersRemoteDatasourceImpl(this._authHttpService);

  @override
  Future<List<RemoteVpnServer>> list() async {
    final Response response = await _authHttpService.get(ApiRoutes.servers);
    return ApiResponse.fromJson(
      response.data,
      (json) => (json as List).map((s) => RemoteVpnServer.fromJson(s)).toList(),
    ).getData();
  }
}
