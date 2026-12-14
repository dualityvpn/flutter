part of 'welcome_bloc.dart';

@freezed
abstract class WelcomeEvent with _$WelcomeEvent {
  const factory WelcomeEvent.init() = _WelcomeInitEvent;

  const factory WelcomeEvent.googleLogin() = _WelcomeGoogleLoginEvent;
}
