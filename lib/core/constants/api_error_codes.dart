/// Centralized API error codes returned from the backend.
///
/// All API error codes should be defined here to avoid duplication
/// and provide a single source of truth for error handling.
abstract class ApiErrorCodes {
  /// Traffic is not available / No internet connection available
  static const int trafficNotAvailable = 12003;

  /// VPN privacy policy not accepted by user
  static const int policyNotAccepted = 12080;

  /// Referral or promo code: empty, unknown
  static const int referralCodeRequired = 13201;
  static const int invalidReferralCode = 13202;

  /// Referral code: the user's own
  static const int selfReferralNotAllowed = 13203;

  /// Referral or promo code: expired or out of uses
  static const int referralCodeExpiredOrLimitReached = 13204;

  /// Referral or promo code: the account was referred before, or used a code of the campaign
  static const int userAlreadyReferred = 13205;
  static const int campaignAlreadyUsed = 13206;

  /// Referral traffic reward while the account has unlimited traffic
  static const int rewardUnavailableForUnlimitedTraffic = 13301;

  /// Voucher key: unknown, mistyped or revoked
  static const int voucherKeyNotFound = 15001;

  /// Voucher key: redeemed before
  static const int voucherKeyAlreadyRedeemed = 15002;

  /// Voucher key: its product left the catalogue; the key stays valid
  static const int voucherProductGone = 15004;

  /// Voucher key: the account has an active subscription; the key stays valid until it ends
  static const int voucherAccountSubscribed = 15008;
}
