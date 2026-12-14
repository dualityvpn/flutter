import 'package:duality/generated/product_config.dart';

/// Store product id of the other billing period of the same plan
/// (monthly <-> yearly); null when [storeProductId] is not a subscription.
String? getPairedProduct(String storeProductId) {
  final ConfigProduct? product = ConfigProduct.fromStoreProductId(storeProductId);
  if (product == null || !product.isSubscription) return null;

  return ConfigProduct.values
      .where((p) => p.isSubscription && p.accessLevel == product.accessLevel && p != product)
      .firstOrNull
      ?.storeProductId;
}

/// True when [storeProductId] is a subscription; one-time data packages are no longer sold.
bool isSubscription(String storeProductId) =>
    ConfigProduct.fromStoreProductId(storeProductId)?.isSubscription ?? false;
