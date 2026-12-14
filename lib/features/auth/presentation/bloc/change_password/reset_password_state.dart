part of 'reset_password_bloc.dart';

@freezed
sealed class ResetPasswordState with _$ResetPasswordState {
  const factory ResetPasswordState.initial({
    @Default(false) bool mailWasSent,
    @Default(false) bool isLoading,
    final Failure? failure,
    @Default(false) bool showMessage,
  }) = _Initial;
}
