import 'package:dio/dio.dart';
import 'package:duality/core/constants/api_routes.dart';
import 'package:duality/core/services/http/auth_http_service.dart';
import 'package:duality/features/referral/data/models/referral_models.dart';
import 'package:duality/features/shared/data/models/api_response.dart';
import 'package:injectable/injectable.dart';

part 'package:duality/features/referral/data/datasources/remote/referral_remote_datasource_impl.dart';

abstract interface class ReferralRemoteDatasource {
  Future<ApplyReferralCodeResponse> applyReferralCode({
    String? referralCode,
    String? referrerUserId,
  });

  Future<ValidateReferralCodeResponse> validateReferralCode(String code);

  Future<GetDeferredRewardsResponse> getDeferredRewards();

  Future<ClaimDeferredRewardResponse> claimDeferredReward(String rewardId);

  /// Redeems a typed code (a voucher key, a referral or a promo code) as the backend recognises it.
  Future<RedeemedCode> redeemCode(String code);
}
