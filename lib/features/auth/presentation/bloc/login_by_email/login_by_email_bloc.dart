import 'dart:async';

import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/services/appsflyer/appsflyer_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/referral/referral_service.dart';
import 'package:duality/features/application/data/datasources/app_inner_datasource.dart';
import 'package:duality/features/application/presentation/bloc/app_bloc.dart';
import 'package:duality/features/auth/domain/entities/login_entity.dart';
import 'package:duality/features/auth/domain/repositories/google_repository.dart';
import 'package:duality/features/auth/domain/usecases/firebase_login.dart';
import 'package:duality/features/auth/domain/usecases/firebase_login_params.dart';
import 'package:duality/features/auth/domain/usecases/login_by_email.dart';
import 'package:duality/features/auth/presentation/mixins/google_sign_in_mixin.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'login_by_email_bloc.freezed.dart';

part 'login_by_email_event.dart';

part 'login_by_email_state.dart';

@injectable
class LoginByEmailBloc extends Bloc<LoginByEmailEvent, LoginByEmailState> with GoogleSignInMixin {
  final LoginByEmailUseCase _loginByEmailUseCase;
  final LoggerService _loggerService;
  final FirebaseLoginUseCase _firebaseLoginUseCase;
  final AppInnerDatasource _appInnerDatasource;
  final GoogleRepository _googleRepository;
  final ReferralService _referralService;
  final AppsFlyerService _appsFlyerService;

  LoginByEmailBloc(
    this._loginByEmailUseCase,
    this._loggerService,
    this._firebaseLoginUseCase,
    this._appInnerDatasource,
    this._googleRepository,
    this._referralService,
    this._appsFlyerService,
  ) : super(_Initial()) {
    on<EmailLoginEvent>(_onEmailLogin);
    on<_LoginByEmailSwitchMessageEvent>(_onSwitchMessage);
    on<_ByEmailGoogleLoginEvent>(_onGoogleLogin);
  }

  FutureOr<void> _onEmailLogin(
    EmailLoginEvent event,
    Emitter<LoginByEmailState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    final LoginEntity params = LoginEntity(
      username: event.email,
      password: event.password,
    );

    try {
      await _loginByEmailUseCase.call(params);
      _loggerService.log('✅ LoginByEmailBloc: Email login successful');

      // Apply stored referral code post-auth (email login doesn't support referral in request)
      try {
        final applied = await _referralService.applyStoredReferralCode();
        if (applied) {
          _loggerService.log('✅ Referral code applied after email login');
        }
      } catch (e) {
        _loggerService.handle(e, msg: 'Failed to apply referral code after email login');
      }

      emit(state.copyWith(isLoading: false));
    } catch (e) {
      final failure = e is Failure ? e : UnknownFailure(error: e);
      emit(
        state.copyWith(
          failure: failure,
          isLoading: false,
          showMessage: true,
        ),
      );
    }
  }

  FutureOr<void> _onSwitchMessage(
    _LoginByEmailSwitchMessageEvent event,
    Emitter<LoginByEmailState> emit,
  ) async => emit(state.copyWith(showMessage: !state.showMessage));

  FutureOr<void> _onGoogleLogin(
    _ByEmailGoogleLoginEvent event,
    Emitter<LoginByEmailState> emit,
  ) async {
    _loggerService.log('🔥 LoginByEmailBloc: Starting Google login');
    emit(state.copyWith(isLoading: true));

    // Initialize Google Sign-In before authentication (DRY via mixin)
    await initializeGoogleSignIn(_googleRepository);

    // Get stored referral data from AppsFlyer before login
    final referralData = await _appsFlyerService.getStoredReferralData();

    _loggerService.log('📥 LoginByEmailBloc: Referral data - code: ${referralData.promoCode}, referrer: ${referralData.referrerId}');

    // Create params with referral info
    final params = FirebaseLoginParams(
      scopes: ['email', 'profile'],
      referralCode: referralData.promoCode,
      referrerUserId: referralData.referrerId,
    );

    try {
      final token = await _firebaseLoginUseCase(params);
      _loggerService.log('✅ LoginByEmailBloc: Login successful, token: $token');
      emit(state.copyWith(isLoading: false));

      // Clear stored referral data after successful login
      // (codes were already sent in login request)
      await _appsFlyerService.clearStoredReferralData();

      _appInnerDatasource.appStream.add(
        const AppEvent.switchNavigation(AppRoutes.main),
      );
      _loggerService.log('🚀 LoginByEmailBloc: Switched to authorized state');
    } catch (e) {
      final failure = e is Failure ? e : UnknownFailure(error: e);
      _loggerService.log('❌ LoginByEmailBloc: Login failed - $failure');
      emit(state.copyWith(isLoading: false));
    }
  }
}
