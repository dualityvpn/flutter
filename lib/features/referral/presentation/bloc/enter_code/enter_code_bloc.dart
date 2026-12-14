import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/features/profile/domain/entities/profile_entity.dart';
import 'package:duality/features/profile/domain/usecases/load_profile.dart';
import 'package:duality/features/referral/domain/entities/redeemed_code_entity.dart';
import 'package:duality/features/referral/domain/usecases/redeem_code.dart';
import 'package:duality/features/service_plan/domain/usecases/get_limits.dart';
import 'package:duality/features/service_plan/domain/usecases/update_and_get_adapty_profile.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'enter_code_bloc.freezed.dart';
part 'enter_code_event.dart';
part 'enter_code_state.dart';

@injectable
class EnterCodeBloc extends Bloc<EnterCodeEvent, EnterCodeState> {
  final RedeemCodeUseCase _redeemCodeUseCase;
  final LoadProfileUseCase _loadProfileUseCase;
  final GetLimitsUseCase _getLimitsUseCase;
  final UpdateAndGetAdaptyProfileUseCase _updateAndGetAdaptyProfileUseCase;

  EnterCodeBloc(
    this._redeemCodeUseCase,
    this._loadProfileUseCase,
    this._getLimitsUseCase,
    this._updateAndGetAdaptyProfileUseCase,
  ) : super(const _Initial()) {
    on<_EnterCodeSwitchMessageEvent>(_onSwitchMessage);
    on<_EnterCodeRedeemEvent>(_onRedeem);
  }

  FutureOr<void> _onSwitchMessage(
    _EnterCodeSwitchMessageEvent event,
    Emitter<EnterCodeState> emit,
  ) async => emit(state.copyWith(showMessage: !state.showMessage));

  FutureOr<void> _onRedeem(
    _EnterCodeRedeemEvent event,
    Emitter<EnterCodeState> emit,
  ) async {
    final String code = event.code.trim();
    if (code.isEmpty || state.isLoading) {
      return;
    }
    emit(state.copyWith(isLoading: true, failure: null, redeemed: null));
    final Either<Failure, RedeemedCodeEntity> either = await _redeemCodeUseCase
        .call(code);
    await either.fold(
      (failure) async => emit(
        state.copyWith(isLoading: false, failure: failure, showMessage: true),
      ),
      (redeemed) async {
        emit(state.copyWith(isLoading: false, redeemed: redeemed));
        await _refreshAccount(redeemed);
      },
    );
  }

  /// The answer says what was redeemed; what the account has now is read back from the backend
  /// (a voucher's tier arrives through the Adapty webhook, a referral's traffic in the limits).
  Future<void> _refreshAccount(RedeemedCodeEntity redeemed) async {
    try {
      switch (redeemed) {
        case VoucherRedeemedEntity():
          final ProfileEntity profile = await _loadProfileUseCase.call(null);
          await _updateAndGetAdaptyProfileUseCase.call(profile);
        case ReferralAppliedEntity():
          await _getLimitsUseCase.call(null);
      }
    } catch (_) {
      // The code is redeemed; the screens that show the account load it again when opened.
    }
  }
}
