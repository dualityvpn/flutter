part of 'change_password_bloc.dart';

@freezed
class ChangePasswordEvent with _$ChangePasswordEvent {
  const factory ChangePasswordEvent.switchMessage() = _ChangePasswordSwitchMessageEvent;

  const factory ChangePasswordEvent.change(ChangePasswordModel changePasswordModel) = _ChangePasswordChangeEvent;
}
