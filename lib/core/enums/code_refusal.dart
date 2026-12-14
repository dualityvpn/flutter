import 'package:duality/core/constants/api_error_codes.dart';

/// Why the backend refused a typed code (`POST /v1/code/redeem`): the voucher and referral refusals,
/// each told to the user in its own words.
enum CodeRefusal {
  notFound,
  alreadyRedeemed,
  unavailable,
  activeSubscription,
  ownCode,
  expired,
  alreadyUsed,
  unlimitedTraffic;

  /// The refusal an API error code stands for; null for a code that is not a code refusal.
  static CodeRefusal? fromApiCode(int code) => switch (code) {
    ApiErrorCodes.voucherKeyNotFound ||
    ApiErrorCodes.referralCodeRequired ||
    ApiErrorCodes.invalidReferralCode => CodeRefusal.notFound,
    ApiErrorCodes.voucherKeyAlreadyRedeemed => CodeRefusal.alreadyRedeemed,
    ApiErrorCodes.voucherProductGone => CodeRefusal.unavailable,
    ApiErrorCodes.voucherAccountSubscribed => CodeRefusal.activeSubscription,
    ApiErrorCodes.selfReferralNotAllowed => CodeRefusal.ownCode,
    ApiErrorCodes.referralCodeExpiredOrLimitReached => CodeRefusal.expired,
    ApiErrorCodes.userAlreadyReferred ||
    ApiErrorCodes.campaignAlreadyUsed => CodeRefusal.alreadyUsed,
    ApiErrorCodes.rewardUnavailableForUnlimitedTraffic =>
      CodeRefusal.unlimitedTraffic,
    _ => null,
  };
}
