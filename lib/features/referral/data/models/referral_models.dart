import 'package:duality/features/profile/data/models/user_status.dart';
import 'package:duality/features/referral/domain/entities/redeemed_code_entity.dart';
import 'package:json_annotation/json_annotation.dart';

part 'referral_models.g.dart';

// MARK: - Referral Data Structure

/// Clear structure for referral attribution data
/// Uses only 2 parameters: referrer_id (user referrals) and code (promo codes)
class ReferralData {
  final String? referrerId;  // User UUID from user referral links
  final String? promoCode;   // Promo code string from marketing campaigns

  const ReferralData({
    this.referrerId,
    this.promoCode,
  });

  /// Parse referral data from a Map/Dictionary (e.g., AppsFlyer callbacks)
  /// Extracts 'referrer_id' and 'code' parameters
  factory ReferralData.fromMap(Map<dynamic, dynamic> data) {
    return ReferralData(
      referrerId: data['referrer_id'] as String?,
      promoCode: data['code'] as String?,
    );
  }

  /// Parse referral data from URL query parameters (e.g., deep links)
  /// Extracts 'referrer_id' and 'code' parameters
  factory ReferralData.fromQueryParams(Map<String, String> queryParams) {
    return ReferralData(
      referrerId: queryParams['referrer_id'],
      promoCode: queryParams['code'],
    );
  }

  bool get hasReferral => referrerId != null || promoCode != null;

  String? get referralValue => promoCode ?? referrerId;
}

// MARK: - Request Models

@JsonSerializable()
class ApplyReferralCodeRequest {
  @JsonKey(name: 'referral_code', includeIfNull: false)
  final String? referralCode;

  @JsonKey(name: 'referrer_user_id', includeIfNull: false)
  final String? referrerUserId;

  const ApplyReferralCodeRequest({
    this.referralCode,
    this.referrerUserId,
  });

  factory ApplyReferralCodeRequest.fromJson(Map<String, dynamic> json) =>
      _$ApplyReferralCodeRequestFromJson(json);

  Map<String, dynamic> toJson() => _$ApplyReferralCodeRequestToJson(this);

  /// Create request from ReferralData structure
  factory ApplyReferralCodeRequest.fromReferralData(ReferralData data) {
    return ApplyReferralCodeRequest(
      referralCode: data.promoCode,
      referrerUserId: data.referrerId,
    );
  }
}

@JsonSerializable()
class RedeemCodeRequest {
  /// The code as typed: the backend tells a voucher key from a referral or promo code.
  final String code;

  const RedeemCodeRequest({required this.code});

  factory RedeemCodeRequest.fromJson(Map<String, dynamic> json) => _$RedeemCodeRequestFromJson(json);

  Map<String, dynamic> toJson() => _$RedeemCodeRequestToJson(this);
}

// MARK: - Response Models

@JsonSerializable()
class ApplyReferralCodeResponse {
  final bool success;

  @JsonKey(name: 'referrer_package_id')
  final String referrerPackageId;

  @JsonKey(name: 'referred_package_id')
  final String referredPackageId;

  @JsonKey(name: 'referrer_id')
  final String? referrerId;

  const ApplyReferralCodeResponse({
    required this.success,
    required this.referrerPackageId,
    required this.referredPackageId,
    this.referrerId,
  });

  factory ApplyReferralCodeResponse.fromJson(Map<String, dynamic> json) =>
      _$ApplyReferralCodeResponseFromJson(json);

  Map<String, dynamic> toJson() => _$ApplyReferralCodeResponseToJson(this);
}

@JsonSerializable()
class ValidateReferralCodeResponse {
  @JsonKey(name: 'is_valid')
  final bool isValid;

  const ValidateReferralCodeResponse({
    required this.isValid,
  });

  factory ValidateReferralCodeResponse.fromJson(Map<String, dynamic> json) =>
      _$ValidateReferralCodeResponseFromJson(json);

  Map<String, dynamic> toJson() => _$ValidateReferralCodeResponseToJson(this);
}

@JsonSerializable()
class DeferredReward {
  final String uuid;

  @JsonKey(name: 'referrer_id')
  final String referrerId;

  @JsonKey(name: 'reward_package_id')
  final String rewardPackageId;

  final String status;

  @JsonKey(name: 'expires_at')
  final String? expiresAt;

  @JsonKey(name: 'claimed_at')
  final String? claimedAt;

  @JsonKey(name: 'created_at')
  final String createdAt;

  const DeferredReward({
    required this.uuid,
    required this.referrerId,
    required this.rewardPackageId,
    required this.status,
    this.expiresAt,
    this.claimedAt,
    required this.createdAt,
  });

  factory DeferredReward.fromJson(Map<String, dynamic> json) =>
      _$DeferredRewardFromJson(json);

  Map<String, dynamic> toJson() => _$DeferredRewardToJson(this);
}

@JsonSerializable()
class GetDeferredRewardsResponse {
  @JsonKey(name: 'deferred_rewards')
  final List<DeferredReward> deferredRewards;

  const GetDeferredRewardsResponse({
    required this.deferredRewards,
  });

  factory GetDeferredRewardsResponse.fromJson(Map<String, dynamic> json) =>
      _$GetDeferredRewardsResponseFromJson(json);

  Map<String, dynamic> toJson() => _$GetDeferredRewardsResponseToJson(this);
}

@JsonSerializable()
class ClaimDeferredRewardResponse {
  final bool success;

  @JsonKey(name: 'reward_package_id')
  final String rewardPackageId;

  @JsonKey(name: 'user_id')
  final String userId;

  const ClaimDeferredRewardResponse({
    required this.success,
    required this.rewardPackageId,
    required this.userId,
  });

  factory ClaimDeferredRewardResponse.fromJson(Map<String, dynamic> json) =>
      _$ClaimDeferredRewardResponseFromJson(json);

  Map<String, dynamic> toJson() => _$ClaimDeferredRewardResponseToJson(this);
}

// MARK: - One field for every code (`POST /v1/code/redeem`)

/// What a typed code was redeemed as: `redeemed.kind` of the answer.
sealed class RedeemedCode {
  const RedeemedCode();

  factory RedeemedCode.fromJson(Map<String, dynamic> json) => switch (json['kind']) {
    'voucher' => VoucherRedeemed.fromJson(json),
    'referral' => ReferralApplied(ApplyReferralCodeResponse.fromJson(json)),
    final kind => throw FormatException('Unknown redeemed code kind: $kind'),
  };

  RedeemedCodeEntity toEntity();
}

@JsonSerializable(createToJson: false)
class VoucherRedeemed extends RedeemedCode {
  @JsonKey(name: 'product_id')
  final String productId;

  @JsonKey(name: 'access_level')
  final AccessLevel accessLevel;

  @JsonKey(name: 'period_months')
  final int periodMonths;

  @JsonKey(name: 'access_until')
  final DateTime accessUntil;

  const VoucherRedeemed({
    required this.productId,
    required this.accessLevel,
    required this.periodMonths,
    required this.accessUntil,
  });

  factory VoucherRedeemed.fromJson(Map<String, dynamic> json) => _$VoucherRedeemedFromJson(json);

  @override
  RedeemedCodeEntity toEntity() => VoucherRedeemedEntity(
    accessLevel: accessLevel,
    accessUntil: accessUntil,
  );
}

/// A referral or promo code: the answer of `/v1/referral/apply`.
class ReferralApplied extends RedeemedCode {
  final ApplyReferralCodeResponse response;

  const ReferralApplied(this.response);

  @override
  RedeemedCodeEntity toEntity() => const ReferralAppliedEntity();
}

class RedeemCodeResponse {
  final RedeemedCode redeemed;

  const RedeemCodeResponse({required this.redeemed});

  factory RedeemCodeResponse.fromJson(Map<String, dynamic> json) =>
      RedeemCodeResponse(redeemed: RedeemedCode.fromJson(json['redeemed'] as Map<String, dynamic>));
}
