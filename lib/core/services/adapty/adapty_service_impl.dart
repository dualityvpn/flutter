part of 'package:duality/core/services/adapty/adapty_service.dart';

@LazySingleton(as: AdaptyService)
class AdaptyServiceImpl implements AdaptyService, AdaptyUIPaywallsEventsObserver, AdaptyUIOnboardingsEventsObserver {
  final Adapty _adapty;
  final AdaptyUI _adaptyUI;
  final LoggerService _loggerService;
  final AppsFlyerService _appsFlyerService;
  final InstallSourceService _installSourceService;

  AdaptyServiceImpl(
    this._adapty,
    this._adaptyUI,
    this._loggerService,
    this._appsFlyerService,
    this._installSourceService,
  );

  @override
  void Function(AdaptyError)? onAdaptyErrorOccurred;
  @override
  void Function(Object)? onUnknownErrorOccurred;
  @override
  void Function(AdaptyInstallationStatus)? onInstallationStatusUpdated;

  @override
  AdaptyInstallationStatus installationStatus = const AdaptyInstallationStatusNotDetermined();

  @override
  List<String> placementsIds = [];

  static const String _kAdaptyPlacementsIdsSeparator = ' ';

  final Completer<void> _activated = Completer<void>();

  /// Placement id by paywall name - a product only knows the name of its paywall.
  final Map<String, String> _placementIdsByPaywallName = {};

  /// Paywall views that were already told their products failed to load.
  final Set<String> _viewsWithProductsFailure = {};

  @override
  Future<void> init(String userId) async {
    try {
      placementsIds = EnvironmentConstants.adaptyPlacementsIds.split(_kAdaptyPlacementsIdsSeparator);

      _adapty.setLogLevel(AdaptyLogLevel.debug);

      var isActivated = false;

      if (kDebugMode) {
        isActivated = await _adapty.isActivated();
      } else {
        isActivated = false;
      }

      if (!isActivated) {
        await _adapty.activate(
          configuration: AdaptyConfiguration(apiKey: EnvironmentConstants.adaptyApiKey)
            ..withLogLevel(AdaptyLogLevel.debug)
            ..withObserverMode(false)
            ..withCustomerUserId(userId)
            ..withIpAddressCollectionDisabled(true)
            ..withAppleIdfaCollectionDisabled(true) // Privacy: Disable IDFA collection (aligned with iOS)
            ..withGoogleAdvertisingIdCollectionDisabled(true)
            ..withActivateUI(true),
        );
      } else {
        _adapty.setupAfterHotRestart();
      }

      if (!_activated.isCompleted) {
        _activated.complete();
      }

      _adaptyUI.setPaywallsEventsObserver(this);
      _adaptyUI.setOnboardingsEventsObserver(this);

      _adapty.onUpdateInstallationDetailsSuccessStream.listen((details) {
        print('#Example# onUpdateInstallationDetailsSuccessStream $details');
        installationStatus = AdaptyInstallationStatusDetermined(details);
        onInstallationStatusUpdated?.call(AdaptyInstallationStatusDetermined(details));
      });

      _adapty.onUpdateInstallationDetailsFailStream.listen((error) {
        print('#Example# onUpdateInstallationDetailsFailStream $error');
      });

      // Adapty reports purchases to AppsFlyer by this id, so it must not wait for the attribution data
      final appsFlyerId = await _appsFlyerService.getAppsFlyerId();
      if (appsFlyerId != null) {
        await callSetIntegrationIdentifier('appsflyer_id', appsFlyerId);
      }

      // Forward AppsFlyer attribution now, or when it arrives
      _appsFlyerService.onAttributionBuffered = _forwardAppsFlyerAttribution;
      await _forwardAppsFlyerAttribution();

      // Set install source attribute for APK vs Store segmentation
      await _setInstallSourceAttribute();
    } catch (e) {
      _loggerService.handle(e);
    }
  }

  /// Forward buffered AppsFlyer attribution to Adapty
  Future<void> _forwardAppsFlyerAttribution() async {
    try {
      final attributionData = _appsFlyerService.getBufferedAttribution();
      if (attributionData == null) {
        _loggerService.log('ℹ️ No AppsFlyer attribution to forward to Adapty');
        return;
      }

      _loggerService.log('📤 Forwarding AppsFlyer attribution to Adapty...');

      // Set AppsFlyer ID as integration identifier if available
      if (attributionData.appsFlyerId != null) {
        await callSetIntegrationIdentifier('appsflyer_id', attributionData.appsFlyerId!);
        _loggerService.log('✅ AppsFlyer ID set in Adapty: ${attributionData.appsFlyerId}');
      }

      // Update attribution data
      await callUpdateAttribution(attributionData.attribution, 'appsflyer');
      _loggerService.log('✅ AppsFlyer attribution forwarded to Adapty successfully');

      // Mark as forwarded to prevent duplicates
      _appsFlyerService.markAttributionForwarded();
    } catch (e) {
      _loggerService.handle(e, msg: 'Failed to forward AppsFlyer attribution to Adapty');
      // Mark as forwarded anyway to prevent retry loops
      _appsFlyerService.markAttributionForwarded();
    }
  }

  /// Set install source attribute for APK vs Store user segmentation
  Future<void> _setInstallSourceAttribute() async {
    try {
      final source = await _installSourceService.getInstallSource();

      final params = AdaptyProfileParameters()
        ..setCustomStringAttribute('install_source', source);

      await callUpdateProfile(params);
      _loggerService.log('Adapty install_source set: $source');
    } catch (e) {
      _loggerService.handle(e, msg: 'Failed to set install source in Adapty');
    }
  }

  @override
  Future<bool> waitUntilActivated({Duration timeout = DurationConstants.adaptyActivationTimeout}) async {
    if (_activated.isCompleted) {
      return true;
    }

    return _activated.future.then((_) => true).timeout(
      timeout,
      onTimeout: () {
        _reportFailure(
          AdaptyOperationException(
            operation: 'waitUntilActivated',
            message: 'Adapty was not activated within ${timeout.inSeconds}s',
          ),
        );
        return false;
      },
    );
  }

  void _reportFailure(AdaptyOperationException failure) =>
      _loggerService.handle(failure, stackTrace: StackTrace.current, msg: 'Adapty operation failed');

  void _reportAdaptyError(
    String operation,
    AdaptyError error, {
    String? placementId,
    String? productId,
  }) => _reportFailure(
    AdaptyOperationException(
      operation: operation,
      placementId: placementId,
      productId: productId,
      code: error.code,
      message: error.message,
    ),
  );

  /// With [operation] set, a failure is also reported as a non-fatal error.
  Future<T?> _withErrorHandling<T>(
    Future<T> Function() body, {
    bool suppressError = false,
    String? operation,
    String? placementId,
    String? productId,
  }) async {
    try {
      return await body();
    } on AdaptyError catch (adaptyError) {
      if (operation != null) {
        _reportAdaptyError(operation, adaptyError, placementId: placementId, productId: productId);
      }
      if (!suppressError) {
        onAdaptyErrorOccurred?.call(adaptyError);
      }
    } catch (e) {
      if (operation != null) {
        _reportFailure(
          AdaptyOperationException(
            operation: operation,
            placementId: placementId,
            productId: productId,
            message: e.toString(),
          ),
        );
      }
      if (!suppressError) {
        onUnknownErrorOccurred?.call(e);
      }
    }

    return null;
  }

  Future<AdaptyPaywall?> callGetPaywallForDefaultAudience(
    String placementId,
  ) async {
    return _withErrorHandling(() async {
      return await _adapty.getPaywallForDefaultAudience(
        placementId: placementId,
      );
    });
  }

  /// overrides
  @override
  Future<AdaptyInstallationStatus?> callGetCurrentInstallationStatus() async {
    return _withErrorHandling(() async {
      final status = await _adapty.getCurrentInstallationStatus();
      installationStatus = status;
      onInstallationStatusUpdated?.call(status);
      return status;
    });
  }

  @override
  Future<AdaptyProfile?> callGetProfile() async {
    return _withErrorHandling(() async {
      return await _adapty.getProfile();
    });
  }

  @override
  Future<void> callIdentifyUser(String customerUserId) async {
    try {
      await _adapty.identify(customerUserId);
    } on AdaptyError catch (adaptyError) {
      onAdaptyErrorOccurred?.call(adaptyError);
    } catch (e) {
      onUnknownErrorOccurred?.call(e);
    }
  }

  @override
  Future<void> callUpdateProfile(AdaptyProfileParameters params) async {
    return _withErrorHandling(() async {
      await _adapty.updateProfile(params);
    });
  }

  @override
  Future<void> callSetIntegrationIdentifier(String key, String value) async {
    return _withErrorHandling(() async {
      await _adapty.setIntegrationIdentifier(key: key, value: value);
    });
  }

  @override
  Future<AdaptyPaywall?> callGetPaywall(
    String paywallId,
    String? locale,
    AdaptyPaywallFetchPolicy fetchPolicy,
  ) async {
    final AdaptyPaywall? paywall = await _withErrorHandling(
      () async => await _adapty.getPaywall(
        placementId: paywallId,
        locale: locale,
        fetchPolicy: fetchPolicy,
        loadTimeout: const Duration(seconds: 5),
      ),
      operation: 'getPaywall',
      placementId: paywallId,
    );
    if (paywall != null) {
      _placementIdsByPaywallName[paywall.name] = paywall.placement.id;
    }
    return paywall;
  }

  @override
  Future<List<AdaptyPaywallProduct>?> callGetPaywallProducts(AdaptyPaywall paywall) async {
    final t = await _withErrorHandling(
      () async {
        return await _adapty.getPaywallProducts(paywall: paywall);
      },
      operation: 'getPaywallProducts',
      placementId: paywall.placement.id,
    );
    return t;
  }

  @override
  Future<AdaptyPurchaseResult?> callMakePurchase(
    AdaptyPaywallProduct product,
    AdaptyPurchaseParameters? parameters,
  ) async {
    try {
      return await _adapty.makePurchase(
        product: product,
        parameters: parameters,
      );
    } on AdaptyError catch (adaptyError) {
      // A cancelled payment is the user's choice, not a failure
      if (adaptyError.code == AdaptyErrorCode.paymentCancelled) {
        return AdaptyPurchaseResultUserCancelled();
      }
      _reportAdaptyError(
        'makePurchase',
        adaptyError,
        placementId: _placementIdsByPaywallName[product.paywallName],
        productId: product.vendorProductId,
      );
      onAdaptyErrorOccurred?.call(adaptyError);
    } catch (e) {
      _reportFailure(
        AdaptyOperationException(
          operation: 'makePurchase',
          placementId: _placementIdsByPaywallName[product.paywallName],
          productId: product.vendorProductId,
          message: e.toString(),
        ),
      );
      onUnknownErrorOccurred?.call(e);
    }

    return null;
  }

  @override
  Future<AdaptyProfile?> callRestorePurchases() async {
    return _withErrorHandling(() async {
      return await _adapty.restorePurchases();
    });
  }

  @override
  Future<void> callUpdateAttribution(
    Map<dynamic, dynamic> attribution,
    String source,
  ) async {
    return _withErrorHandling(() async {
      await _adapty.updateAttribution(
        attribution,
        source: source,
      );
    });
  }

  @override
  Future<void> callLogShowPaywall(AdaptyPaywall paywall) async {
    return _withErrorHandling(() async {
      return await _adapty.logShowPaywall(paywall: paywall);
    });
  }

  @override
  Future<void> callReportTransaction({
    required String transactionId,
    String? variationId,
  }) async {
    return _withErrorHandling(() async {
      return await _adapty.reportTransaction(transactionId: transactionId, variationId: variationId);
    });
  }

  @override
  Future<void> callLogout() async {
    return _withErrorHandling(() async {
      return await _adapty.logout();
    });
  }

  @override
  Future<void> callPresentCodeRedemptionSheet() async {
    return _withErrorHandling(() async {
      return await _adapty.presentCodeRedemptionSheet();
    });
  }

  @override
  Future<void> callUpdateCollectingRefundDataConsent(bool consent) async {
    return _withErrorHandling(() async {
      return await _adapty.updateCollectingRefundDataConsent(consent);
    });
  }

  @override
  Future<void> callUpdateRefundPreference(AdaptyRefundPreference refundPreference) async {
    return _withErrorHandling(() async {
      return await _adapty.updateRefundPreference(refundPreference);
    });
  }

  @override
  Future<String?> callCreateWebPaywallUrl(AdaptyPaywallProduct product) async {
    return _withErrorHandling(() async {
      return await _adapty.createWebPaywallUrl(product: product);
    }, suppressError: true);
  }

  @override
  Future<void> callOpenWebPaywall({
    AdaptyPaywall? paywall,
    AdaptyPaywallProduct? product,
  }) async {
    return _withErrorHandling(() async {
      return await _adapty.openWebPaywall(paywall: paywall, product: product);
    });
  }

  /// AdaptyUIObserver
  @override
  void paywallViewDidAppear(AdaptyUIPaywallView view) {
    print('#Example# paywallViewDidAppear of $view');
  }

  @override
  void paywallViewDidDisappear(AdaptyUIPaywallView view) {
    print('#Example# paywallViewDidDisappear of $view');
    _viewsWithProductsFailure.remove(view.id);
    // Only auto-connect after onboarding paywall, not after traffic exhausted paywall
    final service = getIt<PaywallPresentationService>() as PaywallPresentationServiceImpl;
    if (service.shouldAutoConnectOnDismiss) {
      service.shouldAutoConnectOnDismiss = false;
      service.onPaywallDismissed?.call();
    }
  }

  @override
  void paywallViewDidPerformAction(AdaptyUIPaywallView view, AdaptyUIAction action) async {
    print('#Example# paywallViewDidPerformAction ${action.runtimeType} of $view');

    switch (action) {
      case const CloseAction():
      case const AndroidSystemBackAction():
        view.dismiss();
        break;
      case OpenUrlAction(url: final url):
        final Uri uri = Uri.parse(url);

        final selectedAction = await view.showDialog(
          title: 'Open URL?',
          content: url,
          primaryActionTitle: 'Cancel',
          secondaryActionTitle: 'OK',
        );

        switch (selectedAction) {
          case AdaptyUIDialogActionType.primary:
            print('#Example# paywallViewDidPerformAction primaryAction');
            break;
          case AdaptyUIDialogActionType.secondary:
            print('#Example# paywallViewDidPerformAction secondaryAction');
            launchUrl(uri, mode: LaunchMode.inAppBrowserView);
            break;
        }
        break;
      default:
        break;
    }
  }

  @override
  void paywallViewDidFailLoadingProducts(AdaptyUIPaywallView view, AdaptyError error) {
    print('#Example# paywallViewDidFailLoadingProducts of $view, error = $error');
    _reportAdaptyError('paywallLoadProducts', error, placementId: view.placementId);

    // The paywall may retry loading - tell the user once per view
    if (_viewsWithProductsFailure.add(view.id)) {
      _showPaywallMessage(view, S.current.subscriptionErrorProductFetchFailed);
    }
  }

  /// Shows [message] on top of the paywall (a Flutter dialog would be hidden behind it).
  Future<void> _showPaywallMessage(
    AdaptyUIPaywallView view,
    String message, {
    String? title,
    bool dismissAfter = false,
  }) async {
    try {
      await view.showDialog(
        title: title ?? S.current.networkErrorUnknown,
        content: message,
        primaryActionTitle: S.current.commonDone,
      );
    } catch (e) {
      _loggerService.handle(e, msg: 'Failed to show a message on the paywall');
    }

    if (dismissAfter) {
      try {
        await view.dismiss();
      } catch (e) {
        _loggerService.handle(e, msg: 'Failed to dismiss the paywall');
      }
    }
  }

  @override
  void paywallViewDidFailRendering(AdaptyUIPaywallView view, AdaptyError error) {
    print('#Example# paywallViewDidFailRendering of $view, error = $error');
    _reportAdaptyError('paywallRender', error, placementId: view.placementId);

    // Nothing usable is on screen - explain and close, so the user is not stuck
    _showPaywallMessage(
      view,
      S.current.subscriptionErrorServer,
      dismissAfter: true,
    );
  }

  @override
  void paywallViewDidFinishPurchase(
    AdaptyUIPaywallView view,
    AdaptyPaywallProduct product,
    AdaptyPurchaseResult purchaseResult,
  ) {
    print('#Example# paywallViewDidFinishPurchase of $view');

    switch (purchaseResult) {
      case AdaptyPurchaseResultSuccess(profile: final profile):
        if (profile.accessLevels['premium']?.isActive ?? false) {
          view.dismiss();
        }
        break;
      case AdaptyPurchaseResultPending():
        _showPaywallMessage(view, S.current.subscriptionsPurchasePending, title: S.current.settingsSubscriptions);
        break;
      case AdaptyPurchaseResultUserCancelled():
        break;
    }
  }

  @override
  void paywallViewDidFailPurchase(AdaptyUIPaywallView view, AdaptyPaywallProduct product, AdaptyError error) {
    print('#Example# paywallViewDidFailPurchase ${product.vendorProductId} of $view, error = $error');

    // A cancelled payment is the user's choice, not a failure
    if (error.code == AdaptyErrorCode.paymentCancelled) {
      return;
    }

    _reportAdaptyError(
      'paywallPurchase',
      error,
      placementId: view.placementId,
      productId: product.vendorProductId,
    );
    _showPaywallMessage(view, S.current.subscriptionErrorPaymentFailed);
  }

  @override
  void paywallViewDidStartRestore(AdaptyUIPaywallView view) {
    print('#Example# paywallViewDidStartRestore of $view');
  }

  @override
  void paywallViewDidFinishRestore(AdaptyUIPaywallView view, AdaptyProfile profile) {
    print('#Example# paywallViewDidFinishRestore of $view');

    _handleFinishRestore(view, profile);
  }

  Future<void> _handleFinishRestore(AdaptyUIPaywallView view, AdaptyProfile profile) async {
    await view.showDialog(
      title: 'Success!',
      content: 'Purchases were successfully restored.',
      primaryActionTitle: 'OK',
    );

    if (profile.accessLevels['premium']?.isActive ?? false) {
      await view.dismiss();
    }
  }

  @override
  void paywallViewDidFailRestore(AdaptyUIPaywallView view, AdaptyError error) {
    print('#Example# paywallViewDidFailRestore of $view, error = $error');

    view.showDialog(
      title: 'Error!',
      content: error.toString(),
      primaryActionTitle: 'OK',
    );
  }

  @override
  void paywallViewDidSelectProduct(AdaptyUIPaywallView view, String productId) {
    print('#Example# paywallViewDidSelectProduct $productId of $view');
  }

  @override
  void paywallViewDidStartPurchase(AdaptyUIPaywallView view, AdaptyPaywallProduct product) {
    print('#Example# paywallViewDidStartPurchase ${product.vendorProductId} of $view');
  }

  @override
  void paywallViewDidFinishWebPaymentNavigation(
    AdaptyUIPaywallView view,
    AdaptyPaywallProduct? product,
    AdaptyError? error,
  ) {
    print('#Example# paywallViewDidFinishWebPaymentNavigation of $view, product = $product, error = $error');
  }

  @override
  void onboardingViewDidFinishLoading(
    AdaptyUIOnboardingView view,
    AdaptyUIOnboardingMeta meta,
  ) {
    print('#Example# onboardingViewDidFinishLoading of $view, meta = $meta');
  }

  @override
  void onboardingViewDidFailWithError(
    AdaptyUIOnboardingView view,
    AdaptyError error,
  ) {
    print('#Example# onboardingViewDidFailWithError of $view, error = $error');
  }

  @override
  void onboardingViewOnCloseAction(
    AdaptyUIOnboardingView view,
    AdaptyUIOnboardingMeta meta,
    String actionId,
  ) {
    print('#Example# onboardingViewOnCloseAction of $view, meta = $meta, actionId = $actionId');

    if (view.isNativeRendering) {
      view.dismiss();
    }
  }

  @override
  void onboardingViewOnPaywallAction(
    AdaptyUIOnboardingView view,
    AdaptyUIOnboardingMeta meta,
    String actionId,
  ) {
    print('#Example# onboardingViewOnPaywallAction of $view, meta = $meta, actionId = $actionId');

    _presentPaywall(actionId);
  }

  Future<void> _presentPaywall(String placementId) async {
    try {
      final paywall = await _adapty.getPaywall(placementId: placementId);
      final paywallView = await _adaptyUI.createPaywallView(paywall: paywall);
      await paywallView.present();
    } catch (e) {
      print('#Example# _presentPaywall error $e');
    }
  }

  @override
  void onboardingViewOnCustomAction(
    AdaptyUIOnboardingView view,
    AdaptyUIOnboardingMeta meta,
    String actionId,
  ) {
    print('#Example# onboardingViewOnCustomAction of $view, meta = $meta, actionId = $actionId');
  }

  @override
  void onboardingViewOnStateUpdatedAction(
    AdaptyUIOnboardingView view,
    AdaptyUIOnboardingMeta meta,
    String elementId,
    AdaptyOnboardingsStateUpdatedParams params,
  ) {
    print('#Example# onboardingViewOnStateUpdatedAction of $view, meta = $meta, elementId = $elementId');

    switch (params) {
      case AdaptyOnboardingsSelectParams(id: final id, value: final value, label: final label):
        print('#Example# onboardingViewOnStateUpdatedAction select $id $value $label');
        break;
      case AdaptyOnboardingsMultiSelectParams(params: final params):
        final paramsString = params.map((e) => '(id: ${e.id}, value: ${e.value}, label: ${e.label})').join(', ');
        print('#Example# onboardingViewOnStateUpdatedAction multiSelect: [$paramsString]');
        break;
      case AdaptyOnboardingsInputParams(input: final input):
        switch (input) {
          case AdaptyOnboardingsTextInput(value: final value):
            print('#Example# onboardingViewOnStateUpdatedAction text $value');
            break;
          case AdaptyOnboardingsEmailInput(value: final value):
            print('#Example# onboardingViewOnStateUpdatedAction email $value');
            break;
          case AdaptyOnboardingsNumberInput(value: final value):
            print('#Example# onboardingViewOnStateUpdatedAction number $value');
            break;
        }
        break;
      case AdaptyOnboardingsDatePickerParams(day: final day, month: final month, year: final year):
        print('#Example# onboardingViewOnStateUpdatedAction datePicker $day $month $year');
        break;
    }
  }

  @override
  void onboardingViewOnAnalyticsEvent(
    AdaptyUIOnboardingView view,
    AdaptyUIOnboardingMeta meta,
    AdaptyOnboardingsAnalyticsEvent event,
  ) {
    switch (event) {
      case AdaptyOnboardingsAnalyticsEventOnboardingStarted():
        print('#Example# onboardingViewOnAnalyticsEvent onboardingStarted, meta = $meta');
        break;
      case AdaptyOnboardingsAnalyticsEventScreenPresented():
        print('#Example# onboardingViewOnAnalyticsEvent screenPresented, meta = $meta');
        break;
      case AdaptyOnboardingsAnalyticsEventScreenCompleted(elementId: final elementId, reply: final reply):
        print(
          '#Example# onboardingViewOnAnalyticsEvent screenCompleted, meta = $meta, elementId = $elementId, reply = $reply',
        );
        break;
      case AdaptyOnboardingsAnalyticsEventSecondScreenPresented():
        print('#Example# onboardingViewOnAnalyticsEvent secondScreenPresented, meta = $meta');
        break;
      case AdaptyOnboardingsAnalyticsEventRegistrationScreenPresented():
        print('#Example# onboardingViewOnAnalyticsEvent registrationScreenPresented, meta = $meta');
        break;
      case AdaptyOnboardingsAnalyticsEventProductsScreenPresented():
        print('#Example# onboardingViewOnAnalyticsEvent productsScreenPresented, meta = $meta');
        break;
      case AdaptyOnboardingsAnalyticsEventUserEmailCollected():
        print('#Example# onboardingViewOnAnalyticsEvent userEmailCollected, meta = $meta');
        break;
      case AdaptyOnboardingsAnalyticsEventOnboardingCompleted():
        print('#Example# onboardingViewOnAnalyticsEvent onboardingCompleted, meta = $meta');
        break;
      case AdaptyOnboardingsAnalyticsEventUnknown(name: final name):
        print('#Example# onboardingViewOnAnalyticsEvent unknown $name');
    }
  }
}
