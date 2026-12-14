part of 'enter_code_bloc.dart';

@freezed
sealed class EnterCodeState with _$EnterCodeState {
  const factory EnterCodeState.initial({
    @Default(false) bool isLoading,
    final Failure? failure,
    @Default(false) bool showMessage,
    final RedeemedCodeEntity? redeemed,
  }) = _Initial;
}
