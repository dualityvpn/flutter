import 'package:duality/core/exceptions/exception_to_failure_converter.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/features/application/data/datasources/app_inner_datasource.dart';
import 'package:duality/features/application/presentation/bloc/app_bloc.dart';
import 'package:duality/features/auth/data/datasources/local/auth_local_datasource.dart';
import 'package:duality/features/auth/data/datasources/local/check_user_auth_local_datasource.dart';
import 'package:duality/features/auth/data/datasources/remote/auth_remote_datasource.dart';
import 'package:duality/features/auth/data/models/firebase_login_model.dart';
import 'package:duality/features/auth/data/models/sign_up_model.dart';
import 'package:duality/features/auth/data/models/token_model.dart';
import 'package:duality/features/auth/domain/entities/login_entity.dart';
import 'package:duality/features/auth/domain/entities/sign_up_entity.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/features/auth/data/repositories/auth_repository_impl.dart';

abstract interface class AuthRepository {
  Future<TokenModel> signUp(SignUpEntity signUpEntity);

  Future<TokenModel> login(LoginEntity loginEntity);

  Future<TokenModel> firebaseLogin(
    String idToken, {
    String? referralCode,
    String? referrerUserId,
  });

  Future<TokenModel> refresh();

  Future<bool> restore(String email);

  Future<TokenModel> getTokenModel();

  Future<bool> checkUserWasAuthorized();
}
