part of 'package:duality/features/dashboard/data/datasource/local/dashboard_local_datasource.dart';

@LazySingleton(as: DashboardLocalDatasource)
class DashboardLocalDatasourceImpl implements DashboardLocalDatasource {
  final SharedPreferencesAsync _sharedPreferences;

  DashboardLocalDatasourceImpl(this._sharedPreferences);
  @override
  Future<bool> get() async => (await _sharedPreferences.getBool(LocalStorageKeys.dashboardWasOpened)) ?? false;

  @override
  Future<void> save() async => await _sharedPreferences.setBool(LocalStorageKeys.dashboardWasOpened, true);
}
