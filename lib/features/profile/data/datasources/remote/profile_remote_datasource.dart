import 'package:dio/dio.dart';
import 'package:duality/core/constants/api_routes.dart';
import 'package:duality/core/services/http/auth_http_service.dart';
import 'package:duality/features/profile/data/models/change_password_model.dart';
import 'package:duality/features/profile/data/models/profile.dart';
import 'package:duality/features/profile/data/models/profile_limits.dart';
import 'package:duality/features/shared/data/models/api_response.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/features/profile/data/datasources/remote/profile_remote_datasource_impl.dart';

abstract interface class ProfileRemoteDatasource {
  Future<Profile> load();

  Future delete();

  Future<ProfileLimits> limits();

  Future changePassword(ChangePasswordModel changePasswordModel);

  Future changeEmail(String email);

  Future manageNotifications();

  Future logout();
}
