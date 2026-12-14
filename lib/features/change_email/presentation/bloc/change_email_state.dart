part of 'change_email_bloc.dart';

@freezed
sealed class ChangeEmailState with _$ChangeEmailState {
  const factory ChangeEmailState.initial({
    @Default(false) bool isLoading,
    final Failure? failure,
    @Default(false) bool showMessage,
  }) = _Initial;
}
