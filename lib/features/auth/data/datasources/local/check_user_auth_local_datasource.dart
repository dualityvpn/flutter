import 'package:duality/core/constants/local_storage_keys.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'package:duality/features/auth/data/datasources/local/check_user_auth_local_datasource_impl.dart';

abstract interface class CheckUserAuthLocalDatasource {
  Future<bool> check();

  Future<void> userWasAuthorized();
}
