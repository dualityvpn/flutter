import 'dart:async';

import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/services/appsflyer/appsflyer_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/referral/referral_service.dart';
import 'package:duality/features/auth/domain/entities/sign_up_entity.dart';
import 'package:duality/features/auth/domain/usecases/sign_up.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'registration_bloc.freezed.dart';
part 'registration_event.dart';
part 'registration_state.dart';

@injectable
class RegistrationBloc extends Bloc<RegistrationEvent, RegistrationState> {
  final SignUpUseCase _signUpUseCase;
  final AppsFlyerService _appsFlyerService;
  final ReferralService _referralService;
  final LoggerService _logger;

  RegistrationBloc(
    this._signUpUseCase,
    this._appsFlyerService,
    this._referralService,
    this._logger,
  ) : super(_Initial()) {
    on<_RegistrationEmailEvent>(_onRegistrationEmail);
    on<_RegistrationSwitchMessageEvent>(_onRegistrationSwitchMessage);
  }

  FutureOr<void> _onRegistrationEmail(
    _RegistrationEmailEvent event,
    Emitter<RegistrationState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));

    // Get stored referral data from AppsFlyer before sign-up
    final referralData = await _appsFlyerService.getStoredReferralData();

    // Create sign-up entity with referral fields
    final signUpEntity = SignUpEntity(
      email: event.signUpEntity.email,
      password: event.signUpEntity.password,
      firstName: event.signUpEntity.firstName,
      lastName: event.signUpEntity.lastName,
      referralCode: referralData.promoCode,
      referrerUserId: referralData.referrerId,
    );

    _logger.log('📝 RegistrationBloc: Signing up with referral - code: ${referralData.promoCode}, referrer: ${referralData.referrerId}');

    try {
      await _signUpUseCase.call(signUpEntity);
      _logger.log('✅ RegistrationBloc: Sign-up successful');
      // Clear stored referral data after successful signup
      // (codes were already sent in signup request)
      await _appsFlyerService.clearStoredReferralData();
      emit(state.copyWith(isLoading: false));
    } catch (e) {
      final failure = e is Failure ? e : UnknownFailure(error: e);
      _logger.log('❌ RegistrationBloc: Sign-up failed - $failure');
      emit(
        state.copyWith(
          failure: failure,
          showMessage: true,
          isLoading: false,
        ),
      );
    }
  }

  FutureOr<void> _onRegistrationSwitchMessage(
    _RegistrationSwitchMessageEvent event,
    Emitter<RegistrationState> emit,
  ) async => emit(state.copyWith(showMessage: !state.showMessage));
}
