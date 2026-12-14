part of 'registration_bloc.dart';

@freezed
sealed class RegistrationState with _$RegistrationState {
  factory RegistrationState({
    @Default(false) bool isLoading,
    final Failure? failure,
    @Default(false) bool showMessage,
    final String? mainScreenName,
  }) = _Initial;
}
