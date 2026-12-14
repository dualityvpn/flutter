part of 'package:duality/features/routing/data/datasources/remote/routing_remote_datasource.dart';

@LazySingleton(as: RoutingRemoteDatasource)
class RoutingRemoteDatasourceImpl implements RoutingRemoteDatasource {
  final AuthHttpService _authHttpService;

  RoutingRemoteDatasourceImpl(this._authHttpService);

  @override
  Future<AvailableRoutesResponse> availableRoutes() async {
    final Response response = await _authHttpService.get(ApiRoutes.availableRoutes);
    return ApiResponse.fromJson(
      response.data,
      AvailableRoutesResponse.fromJsonModel,
    ).getData();
  }
}
