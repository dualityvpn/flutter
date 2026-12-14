/// Build-time values: `--dart-define-from-file deps/env/<env>.json`. The keys are listed in
/// `deps/env/example.json`; the key names are shared with the iOS app. A value the build did not get is
/// an empty string.
abstract class EnvironmentConstants {
  static const environment = String.fromEnvironment('env');
  static const termsAndConditionsUrl = String.fromEnvironment('terms_and_conditions_url');
  static const privacyPolicyUrl = String.fromEnvironment('privacy_policy_url');
  static const bandwidthPolicyUrl = String.fromEnvironment('bandwidth_policy_url');
  static const websiteUrl = String.fromEnvironment('website_url');
  static const vpnPrivacyPolicyUrl = String.fromEnvironment('vpn_privacy_policy_url');
  static const adaptyApiKey = String.fromEnvironment('adapty_api_key');
  static const adaptyPlacementsIds = String.fromEnvironment('adapty_placements_ids');
  // AppsFlyer
  static const appsflyerDevKey = String.fromEnvironment('appsflyer_dev_key');
  static const appsflyerAppId = String.fromEnvironment('appsflyer_app_id');
  static const appsflyerOneLinkId = String.fromEnvironment('appsflyer_one_link_id');
  // Branded domain of the OneLink template (host only, e.g. invite.example.com)
  static const appsflyerOneLinkDomain = String.fromEnvironment('appsflyer_one_link_domain');

  // Backend addresses (AppConfig.defaultForEnvironment). No address is compiled in
  // from anywhere else.
  static const apiTouchEndpoint = String.fromEnvironment('api_touch_endpoint');
  // Base URLs separated by commas, in the order they are tried
  static const apiEndpoints = String.fromEnvironment('api_endpoints');
  static const connectivityConfigUrl = String.fromEnvironment('connectivity_config_url');
  static const encryptionPassword = String.fromEnvironment('encryption_password');
  static const encryptionSalt = String.fromEnvironment('encryption_salt');
  static const encryptionIv = String.fromEnvironment('encryption_iv');

  // Firebase (DefaultFirebaseOptions); the same project as android/app/google-services.json
  static const firebaseApiKey = String.fromEnvironment('firebase_api_key');
  static const firebaseAppId = String.fromEnvironment('firebase_app_id');
  static const firebaseMessagingSenderId = String.fromEnvironment('firebase_messaging_sender_id');
  static const firebaseProjectId = String.fromEnvironment('firebase_project_id');
  static const firebaseStorageBucket = String.fromEnvironment('firebase_storage_bucket');
  static const firebaseClientId = String.fromEnvironment('firebase_client_id');
}
