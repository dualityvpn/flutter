part of 'package:duality/core/services/fcm/datasources/remote/fcm_remote_datasource.dart';

@LazySingleton(
  as: FcmRemoteDatasource,
  env: [
    Environment.dev,
    Environment.prod,
  ],
)
class FcmRemoteDatasourceImpl implements FcmRemoteDatasource {
  final AuthHttpService _httpService;
  final DeviceInfo _deviceInfo;

  FcmRemoteDatasourceImpl(
    this._httpService,
    this._deviceInfo,
  );

  @override
  Future<Response> deleteFirebaseToken({required String token}) async {
    // TODO: A separate method is needed to delete the token
    return await _httpService.post(
      ApiRoutes.profileDevice,
      data: {
        "platform": Platform.isAndroid ? "google" : "apple",
        "device_id": token,
      },
    );
  }

  @override
  Future<Response> sendFirebaseToken({required String token}) async {
    final DeviceType deviceType = _deviceInfo.getDeviceType();
    return await _httpService.post(
      ApiRoutes.profileDevice,
      data: {
        "platform": deviceType.name,
        "device_id": token,
      },
    );
  }
}
