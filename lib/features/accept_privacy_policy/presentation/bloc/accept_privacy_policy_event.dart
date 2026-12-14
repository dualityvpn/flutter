part of 'accept_privacy_policy_bloc.dart';

@freezed
class AcceptPrivacyPolicyEvent with _$AcceptPrivacyPolicyEvent {
  const factory AcceptPrivacyPolicyEvent.accept() = _AcceptPrivacyPolicyAcceptEvent;
}
