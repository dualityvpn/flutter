part of 'accept_privacy_policy_bloc.dart';

@freezed
abstract class AcceptPrivacyPolicyState with _$AcceptPrivacyPolicyState {
  const factory AcceptPrivacyPolicyState.initial({
    @Default(false) bool isLoading,
    @Default(false) bool isAccepted,
  }) = _Initial;
}
