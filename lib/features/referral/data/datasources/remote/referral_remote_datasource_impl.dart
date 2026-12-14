part of 'package:duality/features/referral/data/datasources/remote/referral_remote_datasource.dart';

@LazySingleton(as: ReferralRemoteDatasource)
class ReferralRemoteDatasourceImpl implements ReferralRemoteDatasource {
  final AuthHttpService _authHttpService;

  ReferralRemoteDatasourceImpl(this._authHttpService);

  @override
  Future<ApplyReferralCodeResponse> applyReferralCode({
    String? referralCode,
    String? referrerUserId,
  }) async {
    final Response response = await _authHttpService.post(
      ApiRoutes.referralApply,
      data: ApplyReferralCodeRequest(
        referralCode: referralCode,
        referrerUserId: referrerUserId,
      ).toJson(),
    );
    return ApiResponse.fromJson(
      response.data,
      (json) => ApplyReferralCodeResponse.fromJson(json as Map<String, dynamic>),
    ).getData();
  }

  @override
  Future<ValidateReferralCodeResponse> validateReferralCode(String code) async {
    final Response response = await _authHttpService.post(
      ApiRoutes.referralValidate,
      data: {'referral_code': code},
    );
    return ApiResponse.fromJson(
      response.data,
      (json) => ValidateReferralCodeResponse.fromJson(json as Map<String, dynamic>),
    ).getData();
  }

  @override
  Future<GetDeferredRewardsResponse> getDeferredRewards() async {
    final Response response = await _authHttpService.get(
      ApiRoutes.referralDeferredRewards,
    );
    return ApiResponse.fromJson(
      response.data,
      (json) => GetDeferredRewardsResponse.fromJson(json as Map<String, dynamic>),
    ).getData();
  }

  @override
  Future<ClaimDeferredRewardResponse> claimDeferredReward(String rewardId) async {
    final Response response = await _authHttpService.post(
      ApiRoutes.referralClaimReward(rewardId),
    );
    return ApiResponse.fromJson(
      response.data,
      (json) => ClaimDeferredRewardResponse.fromJson(json as Map<String, dynamic>),
    ).getData();
  }

  @override
  Future<RedeemedCode> redeemCode(String code) async {
    final Response response = await _authHttpService.post(
      ApiRoutes.codeRedeem,
      data: RedeemCodeRequest(code: code).toJson(),
    );
    return ApiResponse.fromJson(
      response.data,
      (json) => RedeemCodeResponse.fromJson(json as Map<String, dynamic>),
    ).getData().redeemed;
  }
}
