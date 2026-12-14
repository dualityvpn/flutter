// Generated from products.json, plans.json and paywalls.json
// DO NOT EDIT - This file is auto-generated

/// The products of config/products.json.
enum ConfigProduct {
  bandwidthLarge(
    id: 'bandwidth_large',
    storeProductId: 'example.data.large',
    accessLevel: 'premium',
    isSubscription: false,
    periodMonths: 0,
    gbLimit: 100,
    trial: null,
  ),
  bandwidthMedium(
    id: 'bandwidth_medium',
    storeProductId: 'example.data.medium',
    accessLevel: 'premium',
    isSubscription: false,
    periodMonths: 0,
    gbLimit: 50,
    trial: null,
  ),
  bandwidthSmall(
    id: 'bandwidth_small',
    storeProductId: 'example.data.small',
    accessLevel: 'premium',
    isSubscription: false,
    periodMonths: 0,
    gbLimit: 10,
    trial: null,
  ),
  basicMonthly(
    id: 'basic_monthly',
    storeProductId: 'example.basic.month',
    accessLevel: 'basic',
    isSubscription: true,
    periodMonths: 1,
    gbLimit: null,
    trial: 'P14D',
  ),
  basicYearly(
    id: 'basic_yearly',
    storeProductId: 'example.basic.year',
    accessLevel: 'basic',
    isSubscription: true,
    periodMonths: 12,
    gbLimit: null,
    trial: 'P14D',
  ),
  premiumMonthly(
    id: 'premium_monthly',
    storeProductId: 'example.premium.month',
    accessLevel: 'premium',
    isSubscription: true,
    periodMonths: 1,
    gbLimit: null,
    trial: 'P14D',
  ),
  premiumYearly(
    id: 'premium_yearly',
    storeProductId: 'example.premium.year',
    accessLevel: 'premium',
    isSubscription: true,
    periodMonths: 12,
    gbLimit: null,
    trial: 'P14D',
  );

  const ConfigProduct({
    required this.id,
    required this.storeProductId,
    required this.accessLevel,
    required this.isSubscription,
    required this.periodMonths,
    required this.gbLimit,
    required this.trial,
  });

  /// Product id in config/products.json.
  final String id;

  /// Google Play product id (`stores.playStore`).
  final String storeProductId;

  /// Access level the product grants (`accessLevel`).
  final String accessLevel;

  /// True for `productType: subscription`, false for one-time packages.
  final bool isSubscription;

  /// Billing period in months; 0 for one-time packages.
  final int periodMonths;

  /// Data included, in GB; null when the product is unlimited.
  final int? gbLimit;

  /// Google Play free trial of a new subscriber (ISO 8601, e.g. P7D); null when there is none.
  final String? trial;

  /// The product sold under [storeProductId], or null when there is none.
  static ConfigProduct? fromStoreProductId(String? storeProductId) {
    for (final product in values) {
      if (product.storeProductId == storeProductId) return product;
    }
    return null;
  }
}

/// config/plans.json `plans.free`.
abstract final class ConfigFreePlan {
  static const int welcomeGb = 2;
  static const int recurringMb = 250;
  static const int recurringTtlDays = 2;
  static const bool enforcementEnabled = true;
  static const int servers = 2;
  static const int maxDevices = 2;
}

/// config/plans.json `plans.basic`.
abstract final class ConfigBasicPlan {
  static const int maxDevices = 3;
}

/// config/plans.json `plans.premium`.
abstract final class ConfigPremiumPlan {
  static const int maxDevices = 6;
}

/// config/plans.json `referral`.
abstract final class ConfigReferral {
  static const int rewardGb = 5;
  static const int referrerRewardGb = 5;
  static const int referredRewardGb = 5;
  static const int codeExpiryDays = 14;
  static const int maxActiveCodesPerUser = 4;
  static const int deferredRewardExpiryDays = 21;
}

/// The paywall placements of config/paywalls.json; [id] is the Adapty placement id.
enum ConfigPaywallPlacement {
  onboarding(
    id: 'example_onboarding',
    titleKey: 'paywallOnboardingTitle',
    adaptyPaywallId: 'example_paywall',
    products: [ConfigProduct.premiumYearly, ConfigProduct.premiumMonthly],
    highlightedProduct: ConfigProduct.premiumYearly,
  ),
  trafficOut(
    id: 'example_traffic_out',
    titleKey: 'paywallTrafficOutTitle',
    adaptyPaywallId: null,
    products: [ConfigProduct.premiumYearly, ConfigProduct.premiumMonthly],
    highlightedProduct: ConfigProduct.premiumYearly,
  );

  const ConfigPaywallPlacement({
    required this.id,
    required this.titleKey,
    required this.adaptyPaywallId,
    required this.products,
    required this.highlightedProduct,
  });

  /// Adapty placement id.
  final String id;

  /// ARB key of the string the title tag shows.
  final String titleKey;

  /// The Adapty paywall assigned to the placement; null until there is one.
  final String? adaptyPaywallId;

  /// The products of the paywall in display order.
  final List<ConfigProduct> products;

  /// The product the paywall selects first.
  final ConfigProduct highlightedProduct;

  /// Every tag of the layout -> the ARB key of the string it shows, the title included.
  Map<String, String> get tags => {...ConfigPaywall.tags, ConfigPaywall.titleTag: titleKey};

  /// The placement with the Adapty placement id [id], or null when there is none.
  static ConfigPaywallPlacement? fromId(String? id) {
    for (final placement in values) {
      if (placement.id == id) return placement;
    }
    return null;
  }
}

/// The custom tags of the paywall layouts (config/paywalls.json).
abstract final class ConfigPaywall {
  /// The tag of the paywall title; each placement maps it to its own string.
  static const String titleTag = 'PW_TITLE';

  /// Every other tag of a layout -> the ARB key of the string it shows.
  static const Map<String, String> tags = {
    'PW_SUBTITLE': 'paywallSubtitle',
    'PW_F1': 'paywallFeature1',
    'PW_F2': 'paywallFeature2',
    'PW_F3': 'paywallFeature3',
    'PW_F4': 'paywallFeature4',
    'PW_YEARLY': 'paywallPlanYearly',
    'PW_MONTHLY': 'paywallPlanMonthly',
    'PW_PER_YEAR': 'paywallPlanPerYear',
    'PW_PER_MONTH': 'paywallPlanPerMonth',
    'PW_SAVE': 'paywallPlanSave',
    'PW_TRIAL_YEARLY': 'paywallTrialLine',
    'PW_TRIAL_MONTHLY': 'paywallTrialLine',
    'PW_CTA_TRIAL': 'paywallCTATrial',
    'PW_CTA': 'paywallCTASubscribe',
    'PW_RENEWAL': 'paywallRenewal',
    'PW_RESTORE': 'paywallRestore',
    'PW_TERMS': 'paywallTerms',
    'PW_PRIVACY': 'paywallPrivacy',
  };

  /// Tags whose string is filled from this product in the store (trial, price, saving).
  static const Map<String, ConfigProduct> tagProducts = {
    'PW_SAVE': ConfigProduct.premiumYearly,
    'PW_TRIAL_YEARLY': ConfigProduct.premiumYearly,
    'PW_TRIAL_MONTHLY': ConfigProduct.premiumMonthly,
  };
}
