part of 'registration_bloc.dart';

@freezed
abstract class RegistrationEvent with _$RegistrationEvent {
  const factory RegistrationEvent.registration(SignUpEntity signUpEntity) = _RegistrationEmailEvent;

  const factory RegistrationEvent.switchMessage() = _RegistrationSwitchMessageEvent;
}
