import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/exceptions/exception_to_failure_converter.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/services/app_user/app_user.dart';
import 'package:duality/core/services/vpn/vpn_interactor.dart';
import 'package:duality/features/application/data/datasources/app_inner_datasource.dart';
import 'package:duality/features/application/presentation/bloc/app_bloc.dart';
import 'package:duality/features/auth/data/datasources/local/auth_local_datasource.dart';
import 'package:duality/features/profile/data/datasources/remote/profile_remote_datasource.dart';
import 'package:duality/features/profile/data/models/change_password_model.dart';
import 'package:duality/features/profile/data/models/profile.dart';
import 'package:duality/features/profile/data/models/profile_limits.dart';
import 'package:duality/features/profile/domain/entities/limits_entity.dart';
import 'package:duality/features/profile/domain/entities/profile_entity.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'package:duality/features/profile/data/repositories/profile_repository_impl.dart';

abstract interface class ProfileRepository {
  Future<Either<Failure, ProfileEntity>> load();

  Future<Either<Failure, void>> delete();

  Future<Either<Failure, void>> changePassword(ChangePasswordModel changePasswordModel);

  Future<Either<Failure, void>> changeEmail(String email);

  Future<Either<Failure, void>> manageNotifications();

  Future<Either<Failure, LimitsEntity>> limits();

  Future<Either<Failure, void>> logout();
}
