import 'package:duality/core/constants/duration_constants.dart';
import 'package:duality/core/constants/local_storage_keys.dart';
import 'package:duality/core/services/app_review/app_review_policy.dart';
import 'package:duality/core/services/appsflyer/appsflyer_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Requests the Google Play rating dialog after successful VPN connections.
///
/// The rules live in [AppReviewPolicy]; this service only counts connections,
/// remembers when the dialog was last requested and talks to the store.
abstract interface class AppReviewService {
  /// Called when a connection started by the user reached the connected state.
  Future<void> onVpnConnected();

  /// Called when a connection attempt failed.
  /// No rating request is made for the rest of this app session.
  void onVpnConnectionFailed();

  /// Opens the app page in the store, for the "Rate us" settings row.
  Future<void> openStoreListing();
}

@LazySingleton(as: AppReviewService)
class AppReviewServiceImpl implements AppReviewService {
  // Kept on the SharedPreferences store: the counters were written there by earlier releases
  final SharedPreferences _prefs;
  final InAppReview _inAppReview;
  final AppsFlyerService _appsFlyerService;
  final LoggerService _loggerService;

  static const AppReviewPolicy _policy = AppReviewPolicy();

  bool _errorThisSession = false;
  bool _requestInProgress = false;

  AppReviewServiceImpl(
    this._prefs,
    this._inAppReview,
    this._appsFlyerService,
    this._loggerService,
  );

  @override
  void onVpnConnectionFailed() => _errorThisSession = true;

  @override
  Future<void> onVpnConnected() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    try {
      final int successfulConnections = await _recordSuccessfulConnection();

      if (_requestInProgress) {
        return;
      }

      if (!_shouldPrompt(successfulConnections)) {
        return;
      }

      _requestInProgress = true;
      try {
        await _requestReview(successfulConnections);
      } finally {
        _requestInProgress = false;
      }
    } catch (e, stackTrace) {
      _loggerService.handle(e, stackTrace: stackTrace, msg: 'Failed to request app review');
    }
  }

  @override
  Future<void> openStoreListing() async {
    try {
      await _inAppReview.openStoreListing();
    } catch (e, stackTrace) {
      _loggerService.handle(e, stackTrace: stackTrace, msg: 'Failed to open store listing');
    }
  }

  /// Increments the counter and remembers the first success. Returns the new count.
  Future<int> _recordSuccessfulConnection() async {
    final int successfulConnections = (_prefs.getInt(LocalStorageKeys.appReviewSuccessfulConnections) ?? 0) + 1;
    await _prefs.setInt(LocalStorageKeys.appReviewSuccessfulConnections, successfulConnections);

    if (_prefs.getInt(LocalStorageKeys.appReviewFirstSuccessfulConnectionAt) == null) {
      await _prefs.setInt(
        LocalStorageKeys.appReviewFirstSuccessfulConnectionAt,
        DateTime.now().millisecondsSinceEpoch,
      );
    }

    return successfulConnections;
  }

  Future<void> _requestReview(int successfulConnections) async {
    // Let the "connected" screen settle before the dialog appears
    await Future<void>.delayed(DurationConstants.appReviewPromptDelay);

    // A connection error may have happened during the delay
    if (_errorThisSession) {
      return;
    }

    if (!await _inAppReview.isAvailable()) {
      _loggerService.log('App review skipped - in-app review is not available');
      return;
    }

    await _inAppReview.requestReview();
    await _prefs.setInt(LocalStorageKeys.appReviewLastPromptedAt, DateTime.now().millisecondsSinceEpoch);
    _loggerService.log('App review requested after $successfulConnections connections');
    await _appsFlyerService.trackReviewPromptRequested(successfulConnections);
  }

  bool _shouldPrompt(int successfulConnections) {
    return _policy.shouldPrompt(
      successfulConnections: successfulConnections,
      firstSuccessfulConnectionAt: _readDate(LocalStorageKeys.appReviewFirstSuccessfulConnectionAt),
      lastPromptedAt: _readDate(LocalStorageKeys.appReviewLastPromptedAt),
      now: DateTime.now(),
      errorThisSession: _errorThisSession,
    );
  }

  DateTime? _readDate(String key) {
    final int? millis = _prefs.getInt(key);
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }
}
