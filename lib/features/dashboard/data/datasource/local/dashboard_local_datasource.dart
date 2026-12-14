import 'package:duality/core/constants/local_storage_keys.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'package:duality/features/dashboard/data/datasource/local/dashboard_local_datasource_impl.dart';

abstract interface class DashboardLocalDatasource {
  Future<void> save();

  Future<bool> get();
}
