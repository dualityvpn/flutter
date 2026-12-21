part of 'package:duality/features/service_plan/data/datasources/remote/vpn_remote_datasource.dart';

@LazySingleton(as: VpnRemoteDatasource)
class VpnRemoteDatasourceImpl implements VpnRemoteDatasource {
  final AuthHttpService _authHttpService;

  VpnRemoteDatasourceImpl(this._authHttpService);

  @override
  Future<ConfigWithOutbound> config(ConfigRequest configRequest, VpnConfigVersion version) async {
    final Response response = await _authHttpService.post(
      switch (version) {
        VpnConfigVersion.v4 => ApiRoutes.configV4,
        VpnConfigVersion.v3 => ApiRoutes.configV3,
      },
      data: configRequest.toJson(),
    );

    // A body that is not a JSON object did not come from the backend (a gateway or proxy page)
    final Object? responseData = response.data;
    if (responseData is! Map<String, dynamic>) {
      throw BadResponseFormatException(message: 'The configuration answer is not a JSON object');
    }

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
