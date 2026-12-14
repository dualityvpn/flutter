part of 'package:duality/features/service_plan/data/datasources/remote/vpn_remote_datasource.dart';

@LazySingleton(as: VpnRemoteDatasource)
class VpnRemoteDatasourceImpl implements VpnRemoteDatasource {
  final AuthHttpService _authHttpService;

  VpnRemoteDatasourceImpl(this._authHttpService);

  @override
  Future<ConfigWithOutbound> config(ConfigRequest configRequest) async {
    final Response response = await _authHttpService.post(
      ApiRoutes.config,
      data: configRequest.toJson(),
    );

    // Parse response once, extract config_id immediately
    final responseData = response.data as Map<String, dynamic>;

    // API returns: {data: {config_id, outbounds, ...}, meta: null}
    // OR: {config_id, outbounds, ...}
    final configData = responseData['data'] as Map<String, dynamic>? ?? responseData;
    final configId = configData['config_id'] as String?;

    // Return typed model with extracted config_id
    return ConfigWithOutbound(
      outboundSettings: {'config': jsonEncode(configData)},
      configId: configId,
    );
  }
}
