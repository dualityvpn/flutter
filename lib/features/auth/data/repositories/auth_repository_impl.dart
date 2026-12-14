part of 'package:duality/features/auth/domain/repositories/auth_repository.dart';

@Singleton(as: AuthRepository)
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDatasource _authRemoteDatasource;
  final ExceptionToFailureConverter _converter;
  final AuthLocalDatasource _authLocalDatasource;
  final CheckUserAuthLocalDatasource _checUserAuthLocalDatasource;
  final AppInnerDatasource _appInnerDatasource;

  AuthRepositoryImpl(
    this._authRemoteDatasource,
    this._converter,
    this._authLocalDatasource,
    this._checUserAuthLocalDatasource,
    this._appInnerDatasource,
  );

  @override
  Future<TokenModel> signUp(SignUpEntity signUpEntity) async {
    try {
      final TokenModel response = await _authRemoteDatasource.signUp(
        SignUpModel(
          email: signUpEntity.email,
          password: signUpEntity.password,
          firstName: signUpEntity.firstName,
          lastName: signUpEntity.lastName,
          device: null,
          referralCode: signUpEntity.referralCode,
          referrerUserId: signUpEntity.referrerUserId,
        ),
      );
      await _saveTokenModel(response);

      return response;
    } catch (e, s) {
      throw _converter.convert(e, s);
    }
  }

  @override
  Future<TokenModel> login(LoginEntity loginEntity) async {
    try {
      final TokenModel response = await _authRemoteDatasource.login(
        loginEntity.toModel(),
      );
      await _saveTokenModel(response);

      return response;
    } catch (e, s) {
      throw _converter.convert(e, s);
    }
  }

  @override
  Future<TokenModel> firebaseLogin(
    String idToken, {
    String? referralCode,
    String? referrerUserId,
  }) async {
    try {
      final firebaseLoginModel = FirebaseLoginModel(
        idToken: idToken,
        fingerprint: 'flutter-android',
        referralCode: referralCode,
        referrerUserId: referrerUserId,
      );

      final TokenModel response = await _authRemoteDatasource.firebaseLogin(
        firebaseLoginModel,
      );
      await _saveTokenModel(response);
      return response;
    } catch (e, s) {
      throw _converter.convert(e, s);
    }
  }

  @override
  Future<TokenModel> refresh() async {
    try {
      final TokenModel tokenModel = await _authLocalDatasource.getTokenModel();
      final TokenModel response = await _authRemoteDatasource.refresh(
        tokenModel.refreshToken,
      );
      await _authLocalDatasource.saveTokenModel(response);

      return response;
    } catch (e, s) {
      throw _converter.convert(e, s);
    }
  }

  @override
  Future<bool> restore(String email) async {
    try {
      await _authRemoteDatasource.restore(email);

      return true;
    } catch (e, s) {
      throw _converter.convert(e, s);
    }
  }

  @override
  Future<TokenModel> getTokenModel() async {
    try {
      final TokenModel tokenModel = await _authLocalDatasource.getTokenModel();

      return tokenModel;
    } catch (e, s) {
      throw _converter.convert(e, s);
    }
  }

  @override
  Future<bool> checkUserWasAuthorized() async {
    try {
      final bool result = await _checUserAuthLocalDatasource.check();

      return result;
    } catch (e, s) {
      throw _converter.convert(e, s);
    }
  }

  Future<void> _saveTokenModel(TokenModel tokenModel) async {
    await Future.wait([
      _authLocalDatasource.saveTokenModel(tokenModel),
      _checUserAuthLocalDatasource.userWasAuthorized(),
    ]);
    _appInnerDatasource.appStream.add(
      const AppEvent.switchNavigation(AppRoutes.main),
    );
  }
}
