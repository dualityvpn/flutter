part of 'package:duality/features/profile/domain/repositories/profile_repository.dart';

@LazySingleton(as: ProfileRepository)
class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileRemoteDatasource _profileRemoteDatasource;
  final ExceptionToFailureConverter _converter;
  final AuthLocalDatasource _authLocalDatasource;
  final AppInnerDatasource _appInnerDatasource;
  final AppUser _appUser;
  final SharedPreferencesAsync _sharedPreferences;
  final VPNInteractor _vpnInteractor;

  ProfileRepositoryImpl(
    this._profileRemoteDatasource,
    this._converter,
    this._authLocalDatasource,
    this._appInnerDatasource,
    this._appUser,
    this._sharedPreferences,
    this._vpnInteractor,
  );

  @override
  Future<Either<Failure, ProfileEntity>> load() async {
    try {
      final Profile profile = await _profileRemoteDatasource.load();
      _appUser.profile = profile.toEntity();
      return Right(profile.toEntity());
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }

  @override
  Future<Either<Failure, void>> delete() async {
    try {
      await _profileRemoteDatasource.delete();
      _appUser.profile = null;
      return const Right(null);
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }

  @override
  Future<Either<Failure, void>> changeEmail(String email) async {
    try {
      await _profileRemoteDatasource.changeEmail(email);
      _appUser.profile = _appUser.profile?.copyWith(email: email);
      return const Right(null);
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }

  @override
  Future<Either<Failure, void>> changePassword(ChangePasswordModel changePasswordModel) async {
    try {
      await _profileRemoteDatasource.changePassword(changePasswordModel);
      return const Right(null);
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }

  @override
  Future<Either<Failure, void>> manageNotifications() async {
    try {
      await _profileRemoteDatasource.manageNotifications();
      return const Right(null);
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }

  @override
  Future<Either<Failure, LimitsEntity>> limits() async {
    try {
      final ProfileLimits limits = await _profileRemoteDatasource.limits();
      _appUser.limits = limits.toEntity();
      return Right(limits.toEntity());
    } catch (e, s) {
      return Left(_converter.convert(e, s));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    await _vpnInteractor.clearLastConfig();
    try {
      await _profileRemoteDatasource.logout();
      await _authLocalDatasource.deleteTokenModel();
      await _sharedPreferences.clear();
      _appInnerDatasource.appStream.add(const AppEvent.switchNavigation(AppRoutes.loginByEmail));
      return const Right(null);
    } catch (e, s) {
      try {
        await _authLocalDatasource.deleteTokenModel();
        _appInnerDatasource.appStream.add(const AppEvent.switchNavigation(AppRoutes.loginByEmail));
      } catch (e, s) {
        return Left(_converter.convert(e, s));
      }
      return Left(_converter.convert(e, s));
    }
  }
}
