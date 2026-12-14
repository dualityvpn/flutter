import 'package:duality/core/constants/local_storage_keys.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'package:duality/core/services/fcm/datasources/local/fcm_local_datasource_impl.dart';

abstract interface class FcmLocalDatasource {
  Future<void> saveEndpoint(String endpoint);

  Future<String?> getEndpoint();
}
