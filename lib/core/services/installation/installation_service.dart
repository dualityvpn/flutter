/// How an install of the app pays for a plan.
enum PurchaseChannel {
  /// In-app purchases of the app store (Google Play billing through Adapty).
  store,

  /// The website's checkout, opened signed in through a magic link: an Android APK installed
  /// outside Google Play, and Windows, which has no app store purchases.
  webCheckout,
}

abstract interface class InstallationService {
  /// Check if the app was installed from APK (sideloaded)
  /// Returns true if installed from APK, false if from Play Store
  /// On iOS or if unable to determine, returns false (safe default - use Play Store flow)
  Future<bool> isInstalledFromApk();

  /// How this install pays. Every way to a plan asks this, and only this.
  Future<PurchaseChannel> purchaseChannel();
}
