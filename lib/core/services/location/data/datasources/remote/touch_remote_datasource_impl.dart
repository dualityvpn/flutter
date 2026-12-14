part of 'package:duality/core/services/location/data/datasources/remote/touch_remote_datasource.dart';

@LazySingleton(as: TouchRemoteDatasource)
class TouchRemoteDatasourceImpl implements TouchRemoteDatasource {
  final AuthHttpService _authHttpService;

  TouchRemoteDatasourceImpl(
    this._authHttpService,
  );

  @override
  Future<TouchInfoResponse> getTouchInfo({String? configId}) async {
    // Use proper model instead of manually building dictionary
    final request = TouchRequest(
      platform: Platform.operatingSystem,
      configId: configId,
    );

    final Response response = await _authHttpService.get(
      ApiRoutes.touch,
      queryParameters: request.toJson(),
    );
    return ApiResponse.fromJson(
      response.data,
      TouchInfoResponse.fromJsonModel,
    ).getData();
  }
}
