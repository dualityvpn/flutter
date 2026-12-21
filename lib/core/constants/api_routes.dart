abstract class ApiRoutes {
  // auth
  static const String signUp = '/v1/auth/signUp';
  static const String login = '/v1/auth/login';
  static const String firebaseLogin = '/v1/auth/login/firebase';
  static const String refresh = '/v1/auth/refresh';
  static const String restore = '/v1/auth/restore';
  static const String logout = '/v1/auth/logout';
  static const String magicLinkGenerate = '/v1/auth/magic-link/generate';

  // profile
  static const String profile = '/v1/profile';
  static const String profileLimits = '/v1/profile/limits';
  static const String profileDevice = '/v1/profile/device';
  static const String changePassword = '/v1/profile/settings/password';
  static const String changeEmail = '/v1/profile/settings/email';
  static const String manageNotifications = '/v1/profile/settings/notifications';

  // servers
  static const String servers = '/v2/vpn/availability';

  // vpn: the enhanced configuration, and the previous one the app falls back to
  static const String configV4 = '/v4/vpn/config';
  static const String configV3 = '/v3/vpn/config';

  // touch
  static const String touch = '/v1/client/connection/touch';

  static const String availableRoutes = '/v2/vpn/availableRoutes';

  // push token
  static const String removePushToken = '/v1/push/remove';

  static const String vpnPrivacyPolicy = '/v1/profile/acceptPolicy';

  // referral
  static const String referralApply = '/v1/referral/apply';
  static const String referralValidate = '/v1/referral/validate';
  static const String referralDeferredRewards = '/v1/referral/deferred_rewards';
  static String referralClaimReward(String rewardId) => '/v1/referral/deferred_rewards/$rewardId/claim';

  // one field for every code: a voucher key, a referral code or a promo code
  static const String codeRedeem = '/v1/code/redeem';
}
