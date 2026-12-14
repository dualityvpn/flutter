part of 'change_email_bloc.dart';

@freezed
class ChangeEmailEvent with _$ChangeEmailEvent {
  const factory ChangeEmailEvent.switchMessage() = _ChangeEmailSwitchMessageEvent;

  const factory ChangeEmailEvent.change(String email) = _ChangeEmailChangeEvent;
}
