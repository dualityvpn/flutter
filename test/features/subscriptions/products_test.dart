import 'package:duality/features/subscriptions/domain/entities/products.dart';
import 'package:duality/generated/product_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('getPairedProduct', () {
    test('switches between the monthly and yearly product of the same plan', () {
      expect(
        getPairedProduct(ConfigProduct.basicMonthly.storeProductId),
        ConfigProduct.basicYearly.storeProductId,
      );
      expect(
        getPairedProduct(ConfigProduct.basicYearly.storeProductId),
        ConfigProduct.basicMonthly.storeProductId,
      );
      expect(
        getPairedProduct(ConfigProduct.premiumMonthly.storeProductId),
        ConfigProduct.premiumYearly.storeProductId,
      );
      expect(
        getPairedProduct(ConfigProduct.premiumYearly.storeProductId),
        ConfigProduct.premiumMonthly.storeProductId,
      );
    });

    test('returns null for one-time packages and unknown ids', () {
      for (final product in ConfigProduct.values.where((p) => !p.isSubscription)) {
        expect(getPairedProduct(product.storeProductId), isNull);
      }
      expect(getPairedProduct('not.a.product'), isNull);
    });
  });

  group('isSubscription', () {
    test('is true for every subscription', () {
      for (final product in ConfigProduct.values.where((p) => p.isSubscription)) {
        expect(isSubscription(product.storeProductId), isTrue);
      }
    });

    test('is false for one-time data packages and unknown ids', () {
      expect(isSubscription(ConfigProduct.bandwidthSmall.storeProductId), isFalse);
      expect(isSubscription(ConfigProduct.bandwidthMedium.storeProductId), isFalse);
      expect(isSubscription(ConfigProduct.bandwidthLarge.storeProductId), isFalse);
      expect(isSubscription('not.a.product'), isFalse);
    });
  });
}
