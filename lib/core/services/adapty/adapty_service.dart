import 'dart:async';

import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:duality/core/constants/duration_constants.dart';
import 'package:duality/core/constants/environment_constants.dart';
import 'package:duality/core/di/injectable.dart';
import 'package:duality/core/services/appsflyer/appsflyer_service.dart';
import 'package:duality/core/services/install_source/install_source_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/paywall/paywall_presentation_service.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:url_launcher/url_launcher.dart';

part 'package:duality/core/services/adapty/adapty_service_impl.dart';

/// A failed Adapty operation, reported to the logger (and Crashlytics) as a non-fatal error.
class AdaptyOperationException implements Exception {
  final String operation;
  final String? placementId;
  final String? productId;
  final int? code;
  final String message;

  const AdaptyOperationException({
    required this.operation,
    required this.message,
    this.placementId,
    this.productId,
    this.code,
  });

  @override
  String toString() =>
      'AdaptyOperationException(operation: $operation, placement: ${placementId ?? 'unknown'}, '
      'product: ${productId ?? 'unknown'}, code: ${code ?? 'unknown'}): $message';
}

abstract interface class AdaptyService {
  void Function(AdaptyError)? onAdaptyErrorOccurred;
  void Function(Object)? onUnknownErrorOccurred;
  void Function(AdaptyInstallationStatus)? onInstallationStatusUpdated;

  AdaptyInstallationStatus get installationStatus;

  List<String> get placementsIds;

  Future<void> init(String userId);

  /// Completes with true once Adapty is activated.
  /// Completes with false if that does not happen within [timeout].
  Future<bool> waitUntilActivated({Duration timeout});

  Future<String?> callCreateWebPaywallUrl(AdaptyPaywallProduct product);

  Future<void> callOpenWebPaywall({
    AdaptyPaywall? paywall,
    AdaptyPaywallProduct? product,
  });

  Future<void> callUpdateCollectingRefundDataConsent(bool consent);

  Future<void> callUpdateRefundPreference(AdaptyRefundPreference refundPreference);

  Future<void> callReportTransaction({
    required String transactionId,
    String? variationId,
  });

  Future<void> callIdentifyUser(String customerUserId);

  Future<void> callLogShowPaywall(AdaptyPaywall paywall);

  Future<AdaptyProfile?> callRestorePurchases();

  Future<void> callLogout();

  Future<void> callPresentCodeRedemptionSheet();

  Future<void> callUpdateAttribution(
    Map<dynamic, dynamic> attribution,
    String source,
  );

  Future<AdaptyInstallationStatus?> callGetCurrentInstallationStatus();

  Future<AdaptyProfile?> callGetProfile();

  Future<void> callUpdateProfile(AdaptyProfileParameters params);

  Future<void> callSetIntegrationIdentifier(
    String key,
    String value,
  );

  Future<AdaptyPaywall?> callGetPaywall(
    String paywallId,
    String? locale,
    AdaptyPaywallFetchPolicy fetchPolicy,
  );

  Future<List<AdaptyPaywallProduct>?> callGetPaywallProducts(AdaptyPaywall paywall);

  Future<AdaptyPurchaseResult?> callMakePurchase(
    AdaptyPaywallProduct product,
    AdaptyPurchaseParameters? parameters,
  );
}
