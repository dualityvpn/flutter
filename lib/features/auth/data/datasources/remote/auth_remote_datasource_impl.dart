part of 'package:duality/features/auth/data/datasources/remote/auth_remote_datasource.dart';

@LazySingleton(as: AuthRemoteDatasource)
class AuthRemoteDatasourceImpl implements AuthRemoteDatasource {
  final HttpService _httpService;

  AuthRemoteDatasourceImpl(this._httpService);

  @override
  Future<TokenModel> signUp(SignUpModel signUpModel) async {
    final Response response = await _httpService.post(
      ApiRoutes.signUp,
      data: signUpModel.toJson(),
    );

    return ApiResponse.fromJson(
      response.data,
      TokenModel.fromJsonModel,
    ).getData();
  }

  @override
  Future<TokenModel> login(LoginModel loginModel) async {
    final Response response = await _httpService.post(
      ApiRoutes.login,
      data: loginModel.toJson(),
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );

    return ApiResponse.fromJson(
      response.data,
      TokenModel.fromJsonModel,
    ).getData();
  }

  @override
  Future<TokenModel> firebaseLogin(FirebaseLoginModel firebaseLoginModel) async {
    final Response response = await _httpService.post(
      ApiRoutes.firebaseLogin,
      data: firebaseLoginModel.toJson(),
      options: Options(contentType: Headers.jsonContentType),
    );

    return ApiResponse.fromJson(
      response.data,
      TokenModel.fromJsonModel,
    ).getData();
  }

  @override
  Future<TokenModel> refresh(String refreshToken) async {
    final Response response = await _httpService.post(
      ApiRoutes.refresh,
      options: Options(headers: {'Authorization': 'Bearer $refreshToken'}),
    );

    return ApiResponse.fromJson(
      response.data,
      TokenModel.fromJsonModel,
    ).getData();
  }

  @override
  Future<void> restore(String email) async => await _httpService.post(
    ApiRoutes.restore,
    data: {"email": email},
  );
}
