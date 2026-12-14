
import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:duality/core/services/adapty/adapty_service.dart';
import 'package:duality/core/services/installation/installation_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/paywall/paywall_tags.dart';
import 'package:duality/generated/product_config.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service responsible for orchestrating paywall presentation logic.
///
/// Shows onboarding paywall on first connect attempt.
/// Shows traffic exhausted paywall when data runs out.
/// VPN auto-connects after onboarding paywall dismissal.
abstract interface class PaywallPresentationService {
  /// Called when user taps Connect.
  /// Returns true if can connect immediately.
  /// Returns false if onboarding paywall will be shown (connect happens after dismissal).
  Future<bool> canPerformConnect();

  /// Shows paywall when traffic is exhausted.
  Future<void> showTrafficExhaustedPaywall();

  /// Debug builds only: shows the paywall of [placementId] right away, without
  /// login, the first-connect check or the APK check. Started from main.dart
  /// by `--dart-define=SHOW_PAYWALL_QA=<placementId>`, for screenshots.
  Future<void> showQaPaywall(String placementId);

  /// Callback triggered after paywall is dismissed - used for auto-connect.
  /// Set this in the bloc/mixin to trigger VPN connection.
  void Function()? onPaywallDismissed;
}

@LazySingleton(as: PaywallPresentationService)
class PaywallPresentationServiceImpl implements PaywallPresentationService {
  final AdaptyService _adaptyService;
  final AdaptyUI _adaptyUI;
  final LoggerService _loggerService;
  final InstallationService _installationService;

  static const String _onboardingShownKey = 'paywall_onboarding_shown';
  static const String _qaUserId = 'paywall-qa';
  bool shouldAutoConnectOnDismiss = false;

  @override
  void Function()? onPaywallDismissed;

  PaywallPresentationServiceImpl(
    this._adaptyService,
    this._adaptyUI,
    this._loggerService,
    this._installationService,
  );

  @override
  Future<bool> canPerformConnect() async {
    // No store paywall where the install pays on the website (an APK install, Windows)
    if (await _installationService.purchaseChannel() == PurchaseChannel.webCheckout) {
      _loggerService.log('Paywall skipped - web checkout install (no store billing)');
      return true;
    }

    // First connect attempt ever - show onboarding paywall
    final prefs = await SharedPreferences.getInstance();
    final hasShownOnboarding = prefs.getBool(_onboardingShownKey) ?? false;

    if (!hasShownOnboarding) {
      await prefs.setBool(_onboardingShownKey, true);
      _loggerService.log('Showing onboarding paywall - first connect');

      shouldAutoConnectOnDismiss = true;
      final shown = await _presentPaywall(ConfigPaywallPlacement.onboarding.id);
      if (!shown) {
        shouldAutoConnectOnDismiss = false;
        _loggerService.log('Onboarding paywall failed to show - allowing connection');
        return true;
      }

      // Paywall was shown - onPaywallDismissed callback will trigger connect
      return false;
    }

    // Subsequent connects - allow directly
    return true;
  }

  @override
  Future<void> showTrafficExhaustedPaywall() async {
    // No store paywall where the install pays on the website (an APK install, Windows)
    if (await _installationService.purchaseChannel() == PurchaseChannel.webCheckout) {
      _loggerService.log('Traffic paywall skipped - web checkout install');
      return;
    }

    _loggerService.log('Showing traffic exhausted paywall');
    await _presentPaywall(ConfigPaywallPlacement.trafficOut.id);
  }

  @override
  Future<void> showQaPaywall(String placementId) async {
    if (!kDebugMode) {
      return;
    }

    _loggerService.log('Showing QA paywall: $placementId');
    await _adaptyService.init(_qaUserId);
    await _presentPaywall(placementId);
  }

  Future<bool> _presentPaywall(String placementId) async {
    try {
      // The paywall texts are localized in Adapty; ask for the device language, which Adapty
      // matches even where the app runs in another language
      final paywall = await _adaptyService.callGetPaywall(
        placementId,
        PlatformDispatcher.instance.locale.languageCode,
        AdaptyPaywallFetchPolicy.reloadRevalidatingCacheData,
      );

      debugPrint('🔍 Paywall fetch result for $placementId: ${paywall?.name ?? "null"}');

      if (paywall == null) {
        _loggerService.log('Failed to fetch paywall: $placementId');
        return false;
      }

      debugPrint('🔍 Paywall hasViewConfiguration: ${paywall.hasViewConfiguration}');

      if (!paywall.hasViewConfiguration) {
        _loggerService.log('Paywall has no view configuration: $placementId');
        return false;
      }

      final paywallView = await _adaptyUI.createPaywallView(
        paywall: paywall,
        customTags: await _customTags(paywall),
      );
      await paywallView.present();

      _loggerService.log('Paywall presented: $placementId');

      return true;
    } catch (e) {
      _loggerService.handle(e, msg: 'Failed to present paywall: $placementId');
      return false;
    }
  }

  /// The layout's custom tags, localised from duality-config.
  /// A placement that is not in the config (e.g. a QA one) shows the onboarding strings.
  Future<Map<String, String>> _customTags(AdaptyPaywall paywall) async {
    final placement = ConfigPaywallPlacement.fromId(paywall.placement.id) ?? ConfigPaywallPlacement.onboarding;

    final products = <ConfigProduct, PaywallTagProduct>{};
    try {
      final paywallProducts = await _adaptyService.callGetPaywallProducts(paywall) ?? [];
      for (final paywallProduct in paywallProducts) {
        final product = ConfigProduct.fromStoreProductId(paywallProduct.vendorProductId);
        if (product != null) {
          products[product] = PaywallTagProduct.fromAdapty(paywallProduct);
        }
      }
    } catch (e) {
      // Without products the trial and saving tags stay empty, the rest still shows
      _loggerService.handle(e, msg: 'Failed to load paywall products: ${paywall.placement.id}');
    }

    return PaywallTags.resolve(placement, products);
  }
}
