part of 'change_password_bloc.dart';

@freezed
sealed class ChangePasswordState with _$ChangePasswordState {
  const factory ChangePasswordState.initial({
    @Default(false) bool isLoading,
    final Failure? failure,
    @Default(false) bool showMessage,
  }) = _Initial;
}
