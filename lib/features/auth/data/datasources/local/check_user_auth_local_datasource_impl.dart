part of 'package:duality/features/auth/data/datasources/local/check_user_auth_local_datasource.dart';

@LazySingleton(as: CheckUserAuthLocalDatasource)
class CheckUserAuthLocalDatasourceImpl implements CheckUserAuthLocalDatasource {
  final SharedPreferencesAsync _localStorageService;

  CheckUserAuthLocalDatasourceImpl(this._localStorageService);

  @override
  Future<bool> check() async => (await _localStorageService.getBool(LocalStorageKeys.userWasAuthorized)) ?? false;

  @override
  Future<void> userWasAuthorized() => _localStorageService.setBool(LocalStorageKeys.userWasAuthorized, true);
}
