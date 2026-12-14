part of 'welcome_bloc.dart';

@freezed
sealed class WelcomeState with _$WelcomeState {
  const factory WelcomeState.initial({
    @Default(false) bool isLoading,
    @Default(false) bool supportsGoogleAuthenticate,
  }) = _Initial;
}
