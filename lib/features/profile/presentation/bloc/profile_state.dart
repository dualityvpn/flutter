part of 'profile_bloc.dart';

@freezed
sealed class ProfileState with _$ProfileState {
  const factory ProfileState.initial() = Initial;

  factory ProfileState.account({
    final Failure? failure,
    final ProfileEntity? profile,
    final LimitsEntity? limits,
    final String? subscriptionName,
    final SubscriptionType? subscriptionType,
    @Default(false) bool isLoading,
    @Default(false) bool showMessage,
  }) = Account;
}
