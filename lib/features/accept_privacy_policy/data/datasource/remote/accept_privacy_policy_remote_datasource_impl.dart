part of 'package:duality/features/accept_privacy_policy/data/datasource/remote/accept_privacy_policy_remote_datasource.dart';

@LazySingleton(as: AcceptPrivacyPolicyRemoteDatasource)
class AcceptPrivacyPolicyRemoteDatasourceImpl implements AcceptPrivacyPolicyRemoteDatasource {
  final AuthHttpService _authHttpService;

  AcceptPrivacyPolicyRemoteDatasourceImpl(this._authHttpService);

  @override
  Future<AcceptPrivacyPolicyResponse> acceptPrivacyPolicy() async {
    final Response response = await _authHttpService.post(
      ApiRoutes.vpnPrivacyPolicy,
      data: {
        'is_accepted_tos': true,
        'is_accepted_privacy_policy': true,
        'is_accepted_bandwidth_policy': true,
      },
    );
    return ApiResponse.fromJson(
      response.data,
      AcceptPrivacyPolicyResponse.fromJsonModel,
    ).getData();
  }
}
