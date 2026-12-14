import 'dart:io';

import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:duality/core/constants/environment_constants.dart';
import 'package:injectable/injectable.dart';

@singleton
class AppsFlyerConfig {
  /// The one place that decides whether the AppsFlyer SDK runs: the SDK has no Windows
  /// implementation, so the Windows app does no attribution and never calls it.
  final bool sdkAvailable = !Platform.isWindows;

  static const String devKey = EnvironmentConstants.appsflyerDevKey;

  static const String oneLinkId = EnvironmentConstants.appsflyerOneLinkId;

  // Branded domain of the OneLink template (the same as in the iOS app).
  // The intent-filter in AndroidManifest.xml claims the same host and the
  // appsflyer_one_link_id path prefix: android/app/build.gradle.kts passes both
  // to the manifest from the same build-time values.
  static const String oneLinkBrandDomain = EnvironmentConstants.appsflyerOneLinkDomain;

  // Referral link parameters (the same as in the iOS app)
  static const String referralCampaign = 'user_referral';
  static const String referralChannel = 'mobile_share';
  static const String inviteMethodParam = 'invite_method';
  static const String referrerIdParam = 'referrer_id';
  static const String deepLinkValueParam = 'deep_link_value';
  static const String referralDeepLinkValue = 'dualityvpn://referral';

  // Tracked events
  static const String inviteSentEvent = 'af_invite_sent';
  static const String referralSignupEvent = 'af_referral_signup';
  static const String referralRewardEvent = 'af_referral_reward';
  static const String reviewPromptRequestedEvent = 'review_prompt_requested';

  // Invitation methods
  static const String inviteMethodLink = 'link';
  static const String inviteMethodQr = 'qr';
  static const String inviteMethodShare = 'share';

  // Review prompt parameters
  static const String connectionsParam = 'connections';

  // SDK initialisation settings
  static const bool registerConversionDataCallback = true;
  static const bool registerOnAppOpenAttributionCallback = true;
  static const bool registerOnDeepLinkingCallback = true;
  static const bool isDebug = false; // Set to true for debugging

  // Referral link parameters for the AppsFlyer User Invite API
  AppsFlyerInviteLinkParams referralInviteLinkParams(String referrerId) => AppsFlyerInviteLinkParams(
    campaign: referralCampaign,
    channel: referralChannel,
    customerID: referrerId,
    brandDomain: oneLinkBrandDomain,
    customParams: {
      referrerIdParam: referrerId,
      deepLinkValueParam: referralDeepLinkValue,
    },
  );
}
