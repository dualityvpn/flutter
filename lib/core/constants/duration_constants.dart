abstract class DurationConstants {
  static const Duration connectTimeout = Duration(seconds: 10);

  static const Duration receiveTimeout = Duration(seconds: 10);

  static const Duration sendTimeout = Duration(seconds: 10);

  static const Duration adaptyPaywallCacheDuration = Duration(minutes: 15);

  static const Duration adaptyActivationTimeout = Duration(seconds: 10);

  static const Duration adaptyProductsRetryDelay = Duration(seconds: 1);

  static const Duration servicePlanUpdateConnection = Duration(seconds: 1);

  static const Duration appReviewPromptDelay = Duration(milliseconds: 1500);
}
