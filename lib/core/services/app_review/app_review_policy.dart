/// Decides whether the store rating dialog may be requested right now.
///
/// Pure logic: no storage, no clock, no platform calls.
class AppReviewPolicy {
  /// Successful VPN connections required before the first request.
  static const int requiredSuccessfulConnections = 3;

  /// Time that must pass after the first successful connection before the first request.
  static const Duration minTimeSinceFirstSuccessfulConnection = Duration(days: 2);

  /// Minimum pause between two requests.
  static const Duration minIntervalBetweenPrompts = Duration(days: 90);

  const AppReviewPolicy();

  bool shouldPrompt({
    required int successfulConnections,
    required DateTime? firstSuccessfulConnectionAt,
    required DateTime? lastPromptedAt,
    required DateTime now,
    required bool errorThisSession,
  }) {
    if (errorThisSession) {
      return false;
    }
    if (successfulConnections < requiredSuccessfulConnections) {
      return false;
    }
    if (firstSuccessfulConnectionAt == null ||
        now.difference(firstSuccessfulConnectionAt) < minTimeSinceFirstSuccessfulConnection) {
      return false;
    }
    if (lastPromptedAt != null && now.difference(lastPromptedAt) < minIntervalBetweenPrompts) {
      return false;
    }
    return true;
  }
}
