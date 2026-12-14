part of 'referral_bloc.dart';

@freezed
class ReferralEvent with _$ReferralEvent {
  const factory ReferralEvent.started() = _Started;
  const factory ReferralEvent.loadDeferredRewards() = _LoadDeferredRewards;
  const factory ReferralEvent.claimReward(String rewardId) = _ClaimReward;
}
