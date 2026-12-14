import 'dart:async';
import 'dart:io';

import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:duality/core/constants/environment_constants.dart';
import 'package:duality/core/services/app_user/app_user.dart';
import 'package:duality/core/services/appsflyer/appsflyer_config.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/features/referral/data/datasources/remote/referral_remote_datasource.dart';
import 'package:duality/features/referral/data/models/referral_models.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';

/// AppsFlyer Service for attribution and analytics
///
/// IMPORTANT PRIVACY NOTES:
/// 1. IP Address Collection: AppsFlyer collects IP addresses by default and cannot be
///    disabled in the SDK code. To anonymize IPs, you must configure it in the
///    AppsFlyer Dashboard: Settings → General → Data Collection → Enable IP Anonymization
///
/// 2. User Consent: This service requires user consent before initialization.
///    Call setUserConsent(true) before initialize() to comply with GDPR/privacy laws.
///
/// 3. Advertising IDs: IDFA/GAID collection is disabled via disableAdvertisingIdentifier: true
///
/// 4. For maximum privacy compliance, also ensure AppsFlyer Dashboard settings:
///    - Enable IP Anonymization
///    - Configure data retention policies
///    - Review privacy settings for your region's requirements
@singleton
class AppsFlyerService {
  final AppsFlyerConfig _config;
  final LoggerService _logger;
  final AppUser _appUser;
  final FlutterSecureStorage _secureStorage;
  final ReferralRemoteDatasource _referralDatasource;

  static const String _promoCodeStorageKey = 'pending_promo_code';
  static const String _referrerIdStorageKey = 'pending_referrer_id';
  static const Duration _generateReferralLinkTimeout = Duration(seconds: 10);

  AppsFlyerService(
    this._config,
    this._logger,
    this._appUser,
    this._secureStorage,
    this._referralDatasource,
  ) {
    final AppsFlyerOptions appsFlyerOptions = AppsFlyerOptions(
      afDevKey: AppsFlyerConfig.devKey,
      appId: Platform.isIOS ? EnvironmentConstants.appsflyerAppId : '',
      showDebug: AppsFlyerConfig.isDebug,
      timeToWaitForATTUserAuthorization: 50, // for iOS 14.5
      appInviteOneLink: AppsFlyerConfig.oneLinkId, // Optional field
      disableAdvertisingIdentifier: true, // Privacy: Disable IDFA/GAID collection
      disableCollectASA: false, //Optional field
      manualStart: true,
    );
    _appsFlyerSdk = AppsflyerSdk(appsFlyerOptions);
  }

  late final AppsflyerSdk _appsFlyerSdk;
  bool _isInitialized = false;
  bool _hasUserConsent = false;

  // Attribution buffering for Adapty integration
  Map<dynamic, dynamic>? _bufferedAttribution;
  String? _bufferedAppsFlyerId;
  bool _attributionForwarded = false;

  // Set by Adapty once it is active, so attribution that arrives after that is still forwarded
  Future<void> Function()? onAttributionBuffered;

  /// Set user consent for tracking and analytics
  /// This should be called before initialize() to comply with privacy regulations
  void setUserConsent(bool hasConsent) {
    _hasUserConsent = hasConsent;
    _logger.log('AppsFlyer user consent set to: $hasConsent');
  }

  /// Initialises the AppsFlyer SDK
  /// Note: This will only initialize if user consent has been granted via setUserConsent()
  /// For privacy compliance, always check user consent before calling this method
  Future<void> initialize() async {
    if (_isInitialized) {
      _logger.log('AppsFlyer already initialized');
      return;
    }

    if (!_config.sdkAvailable) return;

    // Privacy check: Only initialize if user has given consent
    if (!_hasUserConsent) {
      _logger.log('AppsFlyer initialization skipped: User consent not granted');
      return;
    }

    try {
      await _appsFlyerSdk.initSdk(
        registerConversionDataCallback: AppsFlyerConfig.registerConversionDataCallback,
        registerOnAppOpenAttributionCallback: AppsFlyerConfig.registerOnAppOpenAttributionCallback,
        registerOnDeepLinkingCallback: AppsFlyerConfig.registerOnDeepLinkingCallback,
      );

      // Set up conversion data callback listener
      _setupConversionDataListener();

      // Referral links live on the branded domain - the SDK must know it to resolve them
      _appsFlyerSdk.setOneLinkCustomDomain([AppsFlyerConfig.oneLinkBrandDomain]);

      // Start the SDK when it is started manually
      _appsFlyerSdk.startSDK();

      _isInitialized = true;
      _logger.log('AppsFlyer SDK initialized successfully');
    } catch (e) {
      _logger.handle(e, msg: 'Failed to initialize AppsFlyer SDK');
      rethrow;
    }
  }

  /// Set up listener for conversion data (attribution callbacks)
  void _setupConversionDataListener() {
    // Listen to install conversion data
    _appsFlyerSdk.onInstallConversionData((data) {
      _logger.log('📥 AppsFlyer onInstallConversionData received: $data');
      _handleConversionData(data);
    });

    // Listen to app open attribution (for re-engagement)
    _appsFlyerSdk.onAppOpenAttribution((data) {
      _logger.log('📥 AppsFlyer onAppOpenAttribution received: $data');
      _handleConversionData(data);
    });

    // Listen to deep linking
    _appsFlyerSdk.onDeepLinking((result) {
      _logger.log('🔗 AppsFlyer onDeepLinking received: ${result.deepLink?.clickEvent}');
      _handleDeepLinkData(result.deepLink?.clickEvent);
    });
  }

  /// Handle conversion data from AppsFlyer
  /// Extracts only 2 parameters: referrer_id (user referral) and code (promo code)
  /// Updates stored data on every callback to ensure latest codes are available
  Future<void> _handleConversionData(Map<dynamic, dynamic> data) async {
    try {
      final bool isFirstLaunch = data['is_first_launch'] as bool? ?? false;

      // AppsFlyer sends conversion data in this format:
      // {status: success, payload: {code: "VPN_VR", referrer_id: "uuid", ...}}
      // First check if there's a payload object, otherwise check root level
      final Map<dynamic, dynamic>? payload = data['payload'] as Map<dynamic, dynamic>?;
      final Map<dynamic, dynamic> dataToCheck = payload ?? data;

      // Extract using ReferralData factory constructor
      final referralData = ReferralData.fromMap(dataToCheck);

      if (!referralData.hasReferral) {
        _logger.log('ℹ️ No referral data found in conversion data');
        return;
      }

      // Always update stored data with latest referral info
      final String launchType = isFirstLaunch ? 'first launch' : 'foreground';
      _logger.log('📥 Received referral data from AppsFlyer ($launchType) - code: ${referralData.promoCode}, referrer: ${referralData.referrerId}');
      await storeReferralData(referralData);

      // Check if user is authenticated and apply immediately
      if (_appUser.profile != null) {
        _logger.log('✅ User is authenticated, applying referral immediately');
        await _applyStoredReferralCodeImmediately();
      } else {
        _logger.log('⏳ User not authenticated yet, referral data stored for later');
      }

      // Buffer attribution data for Adapty (after referral handling)
      await _bufferAttributionForAdapty(data);
    } catch (e) {
      _logger.handle(e, msg: 'Failed to handle conversion data');
    }
  }

  /// Handle deep link data from AppsFlyer deep linking callback
  /// Extracts referral parameters from deep link click events
  Future<void> _handleDeepLinkData(Map<dynamic, dynamic>? clickEvent) async {
    if (clickEvent == null) {
      _logger.log('ℹ️ No click event data in deep link');
      return;
    }

    try {
      _logger.log('🔗 Processing deep link click event: $clickEvent');

      // Extract using ReferralData factory constructor
      // Keys: 'code' (e.g., "VPN_VR") and 'referrer_id' (UUID)
      final referralData = ReferralData.fromMap(clickEvent);

      if (!referralData.hasReferral) {
        _logger.log('ℹ️ No referral data found in deep link');
        return;
      }

      _logger.log('📥 Received referral data from deep link - code: ${referralData.promoCode}, referrer: ${referralData.referrerId}');
      await storeReferralData(referralData);

      // Apply immediately if user is authenticated
      if (_appUser.profile != null) {
        _logger.log('✅ User is authenticated, applying referral immediately');
        await _applyStoredReferralCodeImmediately();
      } else {
        _logger.log('⏳ User not authenticated yet, referral data will be applied during signup/login');
      }
    } catch (e) {
      _logger.handle(e, msg: 'Failed to handle deep link data');
    }
  }

  /// Store referral data in secure storage
  /// Unified method for storing both promo code and referrer ID
  Future<void> storeReferralData(ReferralData data) async {
    try {
      if (data.promoCode != null) {
        await _secureStorage.write(
          key: _promoCodeStorageKey,
          value: data.promoCode,
        );
      }

      if (data.referrerId != null) {
        await _secureStorage.write(
          key: _referrerIdStorageKey,
          value: data.referrerId,
        );
      }

      _logger.log('💾 Referral data stored in secure storage');
    } catch (e) {
      _logger.handle(e, msg: 'Failed to store referral data');
      rethrow;
    }
  }

  /// Get stored referral data from secure storage
  /// Returns ReferralData model with both promo code and referrer ID
  Future<ReferralData> getStoredReferralData() async {
    try {
      final promoCode = await _secureStorage.read(key: _promoCodeStorageKey);
      final referrerId = await _secureStorage.read(key: _referrerIdStorageKey);

      final data = ReferralData(
        promoCode: promoCode,
        referrerId: referrerId,
      );

      if (data.hasReferral) {
        _logger.log('📖 Retrieved stored referral data');
      }

      return data;
    } catch (e) {
      _logger.handle(e, msg: 'Failed to read stored referral data');
      return const ReferralData();
    }
  }

  /// Clear stored referral data after successful application
  /// Clears both promo code and referrer ID
  Future<void> clearStoredReferralData() async {
    try {
      await Future.wait([
        _secureStorage.delete(key: _promoCodeStorageKey),
        _secureStorage.delete(key: _referrerIdStorageKey),
      ]);
      _logger.log('🗑️ Cleared stored referral data');
    } catch (e) {
      _logger.handle(e, msg: 'Failed to clear stored referral data');
    }
  }

  /// Generates a referral link through the AppsFlyer User Invite API
  /// Returns an empty string if the link could not be obtained
  Future<String> generateReferralLink(String referrerId) async {
    if (!_isInitialized) {
      _logger.log('AppsFlyer not initialized');
      return '';
    }

    final Completer<String> completer = Completer<String>();

    void complete(String link) {
      if (!completer.isCompleted) {
        completer.complete(link);
      }
    }

    try {
      _appsFlyerSdk.generateInviteLink(
        _config.referralInviteLinkParams(referrerId),
        (dynamic result) {
          final dynamic payload = result is Map ? result['payload'] : null;
          final dynamic link = payload is Map ? payload['userInviteURL'] : null;
          complete(link is String ? link : '');
        },
        (dynamic error) {
          _logger.log('Failed to generate referral link: $error');
          complete('');
        },
      );
    } catch (e) {
      _logger.handle(e, msg: 'Failed to generate referral link');
      return '';
    }

    final String link = await completer.future.timeout(
      _generateReferralLinkTimeout,
      onTimeout: () {
        _logger.log('Referral link generation timed out');
        return '';
      },
    );
    _logger.log('Generated referral link: $link');
    return link;
  }

  /// Sends an event
  Future<void> logEvent(String eventName, Map<String, dynamic> eventValues) async {
    if (!_isInitialized) {
      _logger.log('AppsFlyer not initialized');
      return;
    }

    try {
      await _appsFlyerSdk.logEvent(eventName, eventValues);
      _logger.log('AppsFlyer event logged: $eventName with values: $eventValues');
    } catch (e) {
      _logger.handle(e, msg: 'Failed to log AppsFlyer event');
    }
  }

  /// Tracks an invitation being sent
  Future<void> trackInviteSent({String method = AppsFlyerConfig.inviteMethodLink}) async {
    await logEvent(AppsFlyerConfig.inviteSentEvent, {
      AppsFlyerConfig.inviteMethodParam: method,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }

  /// Tracks a request of the store rating dialog
  Future<void> trackReviewPromptRequested(int connections) async {
    await logEvent(AppsFlyerConfig.reviewPromptRequestedEvent, {
      AppsFlyerConfig.connectionsParam: connections,
    });
  }

  /// Tracks a registration by referral
  Future<void> trackReferralSignup(String referrerId, String newUserId) async {
    await logEvent(AppsFlyerConfig.referralSignupEvent, {
      'referrer_id': referrerId,
      'new_user_id': newUserId,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }

  /// Tracks a referral reward
  Future<void> trackReferralReward(String referrerId, String rewardType, dynamic rewardValue) async {
    await logEvent(AppsFlyerConfig.referralRewardEvent, {
      'referrer_id': referrerId,
      'reward_type': rewardType,
      'reward_value': rewardValue,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }

  /// Returns the user's AppsFlyer ID
  Future<String?> getAppsFlyerId() async {
    if (!_isInitialized) {
      _logger.log('AppsFlyer not initialized');
      return null;
    }

    try {
      final id = await _appsFlyerSdk.getAppsFlyerUID();
      _logger.log('AppsFlyer ID: $id');
      return id;
    } catch (e) {
      _logger.handle(e, msg: 'Failed to get AppsFlyer ID');
      return null;
    }
  }

  /// Releases resources
  Future<void> dispose() async {
    _isInitialized = false;
  }

  Future<void> setAppInviteOneLinkID(String oneLinkId, Function callback) async {
    final userId = _appUser.profile?.userId;
    if (userId?.isEmpty ?? true) {
      return;
    }
    if (!_isInitialized) {
      await initialize();
    }
    if (!_isInitialized) {
      return;
    }
    await _appsFlyerSdk.setAppInviteOneLinkID(userId!, callback);
  }

  /// Apply stored referral code immediately for authenticated users
  /// This is called when a deep link is received and the user is already authenticated
  Future<void> _applyStoredReferralCodeImmediately() async {
    try {
      // Get stored referral data
      final referralData = await getStoredReferralData();

      if (!referralData.hasReferral) {
        _logger.log('ℹ️ No stored referral data to apply');
        return;
      }

      _logger.log('🔄 Applying stored referral immediately - code: ${referralData.promoCode}, referrer: ${referralData.referrerId}');

      // Apply BOTH parameters to the API (backend will handle priority)
      final response = await _referralDatasource.applyReferralCode(
        referralCode: referralData.promoCode,
        referrerUserId: referralData.referrerId,
      );

      if (response.success) {
        _logger.log('✅ Referral applied successfully immediately');
        await clearStoredReferralData();

        // Track the referral signup if there's a referrer ID
        if (referralData.referrerId != null && _appUser.profile?.userId != null) {
          await trackReferralSignup(
            referralData.referrerId!,
            _appUser.profile!.userId,
          );
        }
      } else {
        _logger.log('❌ Failed to apply referral immediately');
        // Clear data even on failure
        await clearStoredReferralData();
      }
    } catch (e) {
      _logger.handle(e, msg: 'Failed to apply stored referral code immediately');

      // Clear data on error
      try {
        await clearStoredReferralData();
      } catch (clearError) {
        _logger.handle(clearError, msg: 'Failed to clear stored referral data');
      }
    }
  }

  // ==================== Attribution Buffering for Adapty ====================

  /// Buffer attribution data for forwarding to Adapty
  /// Called after referral handling to avoid interfering with existing logic
  Future<void> _bufferAttributionForAdapty(Map<dynamic, dynamic> data) async {
    try {
      // Only buffer if not already forwarded
      if (_attributionForwarded) {
        _logger.log('ℹ️ Attribution already forwarded to Adapty, skipping buffer');
        return;
      }

      // Store the raw attribution data
      _bufferedAttribution = data;

      // Get and store AppsFlyer ID
      final appsFlyerId = await getAppsFlyerId();
      _bufferedAppsFlyerId = appsFlyerId;

      _logger.log('📦 Attribution buffered for Adapty${appsFlyerId != null ? ' (with ID: $appsFlyerId)' : ' (no ID yet)'}');
      await onAttributionBuffered?.call();
    } catch (e) {
      _logger.handle(e, msg: 'Failed to buffer attribution for Adapty');
      // Non-critical: continue with referral flow
    }
  }

  /// Get buffered attribution data for forwarding to Adapty
  /// Returns null if already forwarded or no data buffered
  AttributionData? getBufferedAttribution() {
    if (_attributionForwarded || _bufferedAttribution == null) {
      return null;
    }
    return AttributionData(
      attribution: _bufferedAttribution!,
      appsFlyerId: _bufferedAppsFlyerId,
    );
  }

  /// Mark attribution as forwarded to prevent duplicate forwarding
  void markAttributionForwarded() {
    _attributionForwarded = true;
    _logger.log('✅ Attribution marked as forwarded to Adapty');
  }
}

/// Data class for buffered attribution
class AttributionData {
  final Map<dynamic, dynamic> attribution;
  final String? appsFlyerId;

  AttributionData({
    required this.attribution,
    this.appsFlyerId,
  });
}
