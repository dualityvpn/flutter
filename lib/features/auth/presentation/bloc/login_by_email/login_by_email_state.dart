part of 'login_by_email_bloc.dart';

@freezed
sealed class LoginByEmailState with _$LoginByEmailState {
  factory LoginByEmailState({
    @Default(false) bool isLoading,
    final Failure? failure,
    @Default(false) bool showMessage,
  }) = _Initial;
}
