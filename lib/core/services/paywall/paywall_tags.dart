import 'package:adapty_flutter/adapty_flutter.dart';
import 'package:duality/generated/l10n.dart';
import 'package:duality/generated/product_config.dart';
import 'package:intl/intl.dart';

/// What the store says about one product of a paywall.
class PaywallTagProduct {
  /// Price of one billing period, in the store currency.
  final double amount;

  /// Billed price as the store formats it, e.g. "$79.99".
  final String price;

  /// Free trial the user can still take, as the store formats it, e.g. "7 days".
  /// Null when there is none.
  final String? trial;

  const PaywallTagProduct({required this.amount, required this.price, this.trial});

  factory PaywallTagProduct.fromAdapty(AdaptyPaywallProduct product) {
    // Adapty only returns the offer when the user is eligible for it
    String? trial;
    for (final phase in product.subscription?.offer?.phases ?? <AdaptySubscriptionPhase>[]) {
      if (phase.paymentMode == AdaptyPaymentMode.freeTrial) {
        trial = phase.localizedNumberOfPeriods ?? phase.localizedSubscriptionPeriod;
      }
    }

    return PaywallTagProduct(
      amount: product.price.amount,
      price: product.price.localizedString ?? '',
      trial: trial,
    );
  }
}

/// Custom tags of the Adapty paywall layouts.
///
/// Which tags a layout has and which string each shows come from
/// paywalls.json of the catalogue ([ConfigPaywall], [ConfigPaywallPlacement]); the
/// strings come from duality-config through [S].
abstract final class PaywallTags {
  /// Every tag of [placement] -> its string in the current locale.
  ///
  /// [products] are the paywall's products in the store; a tag filled from a
  /// product the store did not return is empty.
  static Map<String, String> resolve(
    ConfigPaywallPlacement placement,
    Map<ConfigProduct, PaywallTagProduct> products,
  ) {
    final tags = <String, String>{};
    placement.tags.forEach((tag, key) {
      final product = ConfigPaywall.tagProducts[tag];
      final text = product == null ? string(key) : productString(key, product, products);
      if (text != null) {
        tags[tag] = text;
      }
    });
    return tags;
  }

  /// The string with the ARB key [key]; null when no tag shows it.
  static String? string(String key) => switch (key) {
    'paywallOnboardingTitle' => S.current.paywallOnboardingTitle,
    'paywallTrafficOutTitle' => S.current.paywallTrafficOutTitle,
    'paywallSubtitle' => S.current.paywallSubtitle,
    'paywallFeature1' => S.current.paywallFeature1,
    'paywallFeature2' => S.current.paywallFeature2,
    'paywallFeature3' => S.current.paywallFeature3(ConfigPremiumPlan.maxDevices),
    'paywallFeature4' => S.current.paywallFeature4,
    'paywallPlanYearly' => S.current.paywallPlanYearly,
    'paywallPlanMonthly' => S.current.paywallPlanMonthly,
    'paywallPlanPerYear' => S.current.paywallPlanPerYear,
    'paywallPlanPerMonth' => S.current.paywallPlanPerMonth,
    'paywallCTATrial' => S.current.paywallCTATrial,
    'paywallCTASubscribe' => S.current.paywallCTASubscribe,
    'paywallRenewal' => S.current.paywallRenewal,
    'paywallRestore' => S.current.paywallRestore,
    'paywallTerms' => S.current.paywallTerms,
    'paywallPrivacy' => S.current.paywallPrivacy,
    _ => null,
  };

  /// The string with the ARB key [key] filled from [product] in the store.
  /// Empty when the store has nothing to fill it with; null when no tag shows it.
  static String? productString(
    String key,
    ConfigProduct product,
    Map<ConfigProduct, PaywallTagProduct> products,
  ) {
    final storeProduct = products[product];
    switch (key) {
      case 'paywallTrialLine':
        final trial = storeProduct?.trial;
        if (storeProduct == null || trial == null || storeProduct.price.isEmpty) {
          return '';
        }
        final period = product.periodMonths == 12 ? S.current.paywallPlanPerYear : S.current.paywallPlanPerMonth;
        return S.current.paywallTrialLine(trial, storeProduct.price, period);
      case 'paywallPlanSave':
        final percent = _savingPercent(product, products);
        if (percent <= 0) {
          return '';
        }
        return S.current.paywallPlanSave(NumberFormat.percentPattern().format(percent / 100));
      default:
        return null;
    }
  }

  /// Whole percent [product] saves against paying monthly for the same access, rounded down.
  /// 0 when the store did not return both prices.
  static int _savingPercent(ConfigProduct product, Map<ConfigProduct, PaywallTagProduct> products) {
    final storeProduct = products[product];
    PaywallTagProduct? monthly;
    for (final other in products.keys) {
      if (other.accessLevel == product.accessLevel && other.isSubscription && other.periodMonths == 1) {
        monthly = products[other];
      }
    }
    if (storeProduct == null || monthly == null || monthly.amount <= 0) {
      return 0;
    }

    final saving = 1 - storeProduct.amount / (monthly.amount * product.periodMonths);
    return (saving * 100).floor();
  }
}
