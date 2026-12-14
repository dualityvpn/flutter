part of 'reset_password_bloc.dart';

@freezed
abstract class ResetPasswordEvent with _$ResetPasswordEvent {
  const factory ResetPasswordEvent.sendMailEvent(String email) = _ResetPasswordSendMailEvent;

  const factory ResetPasswordEvent.switchMessage() = _ResetPasswordSwitchMessageEvent;
}
