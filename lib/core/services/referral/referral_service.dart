import 'package:duality/core/services/appsflyer/appsflyer_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/features/referral/data/datasources/remote/referral_remote_datasource.dart';
import 'package:duality/features/referral/data/models/referral_models.dart';
import 'package:injectable/injectable.dart';

@singleton
class ReferralService {
  final AppsFlyerService _appsFlyerService;
  final LoggerService _logger;
  final ReferralRemoteDatasource _remoteDatasource;

  ReferralService(
    this._appsFlyerService,
    this._logger,
    this._remoteDatasource,
  );

  /// Handles the registration of a new user through a referral link
  Future<void> handleReferralSignup(String newUserId, String? referrerId) async {
    if (referrerId == null) {
      _logger.log('No referrer ID found for new user: $newUserId');
      return;
    }

    try {
      // Track the referral registration event
      await _appsFlyerService.trackReferralSignup(referrerId, newUserId);

      // Additional logic can be added here:
      // - Storing the referrer-referral link in the database
      // - Crediting the reward to the referrer
      // - Sending a notification to the referrer

      _logger.log('Referral signup tracked: referrer=$referrerId, new_user=$newUserId');
    } catch (e) {
      _logger.handle(e, msg: 'Failed to track referral signup');
    }
  }

  /// Rewards the referrer
  Future<void> rewardReferrer(String referrerId, String rewardType, dynamic rewardValue) async {
    try {
      // Track the reward event
      await _appsFlyerService.trackReferralReward(referrerId, rewardType, rewardValue);

      // Reward crediting logic can be added here:
      // - Updating the user's balance
      // - Adding bonus subscription days
      // - Crediting additional traffic

      _logger.log('Referrer rewarded: $referrerId, type=$rewardType, value=$rewardValue');
    } catch (e) {
      _logger.handle(e, msg: 'Failed to reward referrer');
    }
  }

  /// Applies a referral code (redemption flow)
  Future<ApplyReferralCodeResponse?> applyReferralCode({
    String? referralCode,
    String? referrerUserId,
  }) async {
    try {
      final response = await _remoteDatasource.applyReferralCode(
        referralCode: referralCode,
        referrerUserId: referrerUserId,
      );
      _logger.log('Referral applied - code: $referralCode, referrer: $referrerUserId');
      return response;
    } catch (e) {
      _logger.handle(e, msg: 'Failed to apply referral');
      rethrow;
    }
  }

  /// Validates a referral code
  Future<bool> validateReferralCode(String code) async {
    try {
      final response = await _remoteDatasource.validateReferralCode(code);
      _logger.log('Referral code validation: ${response.isValid}');
      return response.isValid;
    } catch (e) {
      _logger.handle(e, msg: 'Failed to validate referral code');
      return false;
    }
  }

  /// Returns pending rewards
  Future<List<DeferredReward>> getDeferredRewards() async {
    try {
      final response = await _remoteDatasource.getDeferredRewards();
      _logger.log('Retrieved ${response.deferredRewards.length} deferred rewards');
      return response.deferredRewards;
    } catch (e) {
      _logger.handle(e, msg: 'Failed to get deferred rewards');
      return [];
    }
  }

  /// Claims a reward
  Future<ClaimDeferredRewardResponse?> claimDeferredReward(String rewardId) async {
    try {
      final response = await _remoteDatasource.claimDeferredReward(rewardId);
      _logger.log('Deferred reward claimed successfully: $rewardId');
      return response;
    } catch (e) {
      _logger.handle(e, msg: 'Failed to claim deferred reward');
      return null;
    }
  }

  /// Apply stored referral code from AppsFlyer attribution
  /// This should be called after user authentication
  /// Sends both referral_code and referrer_user_id to backend (both can be present)
  Future<bool> applyStoredReferralCode() async {
    try {
      // Get stored referral data using unified method
      final referralData = await _appsFlyerService.getStoredReferralData();

      if (!referralData.hasReferral) {
        _logger.log('ℹ️ No stored referral data to apply');
        return false;
      }

      _logger.log('🔄 Applying stored referral - code: ${referralData.promoCode}, referrer: ${referralData.referrerId}');

      // Apply BOTH parameters to the API (backend will handle priority)
      final response = await applyReferralCode(
        referralCode: referralData.promoCode,
        referrerUserId: referralData.referrerId,
      );

      if (response != null) {
        _logger.log('✅ Referral applied successfully');
        await _appsFlyerService.clearStoredReferralData();
        return true;
      } else {
        _logger.log('❌ Failed to apply referral');
        // Clear data even on failure (per user's requirement: show error and clear)
        await _appsFlyerService.clearStoredReferralData();
        return false;
      }
    } catch (e) {
      _logger.handle(e, msg: 'Failed to apply stored referral code');

      // Clear data on error (per user's requirement: show error and clear)
      try {
        await _appsFlyerService.clearStoredReferralData();
      } catch (clearError) {
        _logger.handle(clearError, msg: 'Failed to clear stored referral data');
      }

      rethrow;
    }
  }
}
