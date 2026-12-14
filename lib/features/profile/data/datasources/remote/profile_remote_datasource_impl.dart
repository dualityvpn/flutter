part of 'package:duality/features/profile/data/datasources/remote/profile_remote_datasource.dart';

@LazySingleton(as: ProfileRemoteDatasource)
class ProfileRemoteDatasourceImpl implements ProfileRemoteDatasource {
  final AuthHttpService _authHttpService;

  ProfileRemoteDatasourceImpl(this._authHttpService);

  @override
  Future<Profile> load() async {
    final Response response = await _authHttpService.get(ApiRoutes.profile);
    return ApiResponse.fromJson(
      response.data,
      Profile.fromJsonModel,
    ).getData();
  }

  @override
  Future changeEmail(String email) async {
    await _authHttpService.patch(
      ApiRoutes.changeEmail,
      data: {'email': email},
    );
  }

  @override
  Future changePassword(ChangePasswordModel changePasswordModel) async {
    await _authHttpService.patch(
      ApiRoutes.changePassword,
      data: changePasswordModel.toJson(),
    );
  }

  @override
  Future delete() async => await _authHttpService.delete(ApiRoutes.profile);

  @override
  Future<ProfileLimits> limits() async {
    final Response response = await _authHttpService.get(ApiRoutes.profileLimits);
    return ApiResponse.fromJson(
      response.data,
      ProfileLimits.fromJsonModel,
    ).getData();
  }

  @override
  Future manageNotifications() async => await _authHttpService.patch(ApiRoutes.manageNotifications);

  @override
  Future logout() async => await _authHttpService.post(ApiRoutes.logout);
}
