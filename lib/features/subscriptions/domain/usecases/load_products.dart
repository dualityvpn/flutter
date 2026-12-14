import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:duality/core/constants/duration_constants.dart';
import 'package:duality/core/services/adapty/adapty_service.dart';
import 'package:injectable/injectable.dart';

@injectable
class LoadProuctsUseCase {
  final AdaptyService _adaptyService;

  const LoadProuctsUseCase(this._adaptyService);

  /// How many times the products are requested before giving up.
  static const int maxAttempts = 3;

  /// Waits until Adapty is activated, then loads the products of every placement.
  /// While nothing is loaded the request is repeated with a growing pause.
  /// An empty result means loading failed.
  Future<Map<AdaptyPaywall, List<AdaptyPaywallProduct>>> call() async {
    final bool isActivated = await _adaptyService.waitUntilActivated(
      timeout: DurationConstants.adaptyActivationTimeout,
    );
    if (!isActivated) {
      return {};
    }

    for (int attempt = 1; attempt < maxAttempts; attempt++) {
      final products = await _loadFromAllPlacements();
      if (products.isNotEmpty) {
        return products;
      }
      await Future<void>.delayed(DurationConstants.adaptyProductsRetryDelay * attempt);
    }

    return _loadFromAllPlacements();
  }

  Future<Map<AdaptyPaywall, List<AdaptyPaywallProduct>>> _loadFromAllPlacements() async {
    List<Future<Map<AdaptyPaywall, List<AdaptyPaywallProduct>>?>> futureProducts = List.generate(
      _adaptyService.placementsIds.length,
      (index) => _getProducts(_adaptyService.placementsIds[index]),
    );

    final List<Map<AdaptyPaywall, List<AdaptyPaywallProduct>>?> productsByPaywalls = await Future.wait(futureProducts);
    Map<AdaptyPaywall, List<AdaptyPaywallProduct>> products = {};
    for (var product in productsByPaywalls) {
      if (product == null) {
        continue;
      }
      products.addAll(product);
    }
    return products;
  }

  Future<Map<AdaptyPaywall, List<AdaptyPaywallProduct>>?> _getProducts(String placementId) async {
    final paywall = await _adaptyService.callGetPaywall(
      placementId,
      null,
      AdaptyPaywallFetchPolicy.returnCacheDataIfNotExpiredElseLoad(DurationConstants.adaptyPaywallCacheDuration),
    );
    if (paywall == null) {
      return null;
    }

    final products = await _adaptyService.callGetPaywallProducts(paywall);
    if (products?.isEmpty ?? true) {
      return null;
    }

    return {paywall: products!};
  }
}
