part of 'enter_code_bloc.dart';

@freezed
class EnterCodeEvent with _$EnterCodeEvent {
  const factory EnterCodeEvent.switchMessage() = _EnterCodeSwitchMessageEvent;

  /// [code] as typed: the backend tells a voucher key from a referral or promo code.
  const factory EnterCodeEvent.redeem(String code) = _EnterCodeRedeemEvent;
}
