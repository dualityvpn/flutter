import 'package:dio/dio.dart';
import 'package:duality/core/constants/api_routes.dart';
import 'package:duality/core/services/http/http_service.dart';
import 'package:duality/features/auth/data/models/firebase_login_model.dart';
import 'package:duality/features/auth/data/models/login_model.dart';
import 'package:duality/features/auth/data/models/sign_up_model.dart';
import 'package:duality/features/auth/data/models/token_model.dart';
import 'package:duality/features/shared/data/models/api_response.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/features/auth/data/datasources/remote/auth_remote_datasource_impl.dart';

abstract interface class AuthRemoteDatasource {
  Future<TokenModel> signUp(SignUpModel signUpModel);

  Future<TokenModel> login(LoginModel loginModel);

  Future<TokenModel> firebaseLogin(FirebaseLoginModel firebaseLoginModel);

  Future<TokenModel> refresh(String refreshToken);

  Future<void> restore(String email);
}
