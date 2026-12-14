part of 'package:duality/core/services/fcm/datasources/local/fcm_local_datasource.dart';

@LazySingleton(as: FcmLocalDatasource)
class FcmLocalDatasourceImpl implements FcmLocalDatasource {
  final SharedPreferencesAsync _localStorageService;

  FcmLocalDatasourceImpl(this._localStorageService);

  @override
  Future<void> saveEndpoint(String endpoint) async =>
      await _localStorageService.setString(LocalStorageKeys.fcmEndpoint, endpoint);

  @override
  Future<String?> getEndpoint() async => await _localStorageService.getString(LocalStorageKeys.fcmEndpoint);
}
