part of 'referral_bloc.dart';

@freezed
sealed class ReferralState with _$ReferralState {
  const factory ReferralState.initial({
    @Default([]) List<DeferredReward> deferredRewards,
    @Default(false) bool isLoading,
    String? errorMessage,
  }) = _Initial;
}
