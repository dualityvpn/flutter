part of 'login_by_email_bloc.dart';

@freezed
abstract class LoginByEmailEvent with _$LoginByEmailEvent {
  const factory LoginByEmailEvent.emailLoginEvent({
    required String email,
    required String password,
  }) = EmailLoginEvent;

  const factory LoginByEmailEvent.switchMessage() =
      _LoginByEmailSwitchMessageEvent;

  const factory LoginByEmailEvent.googleLogin() = _ByEmailGoogleLoginEvent;
}
