import 'dart:async';

import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/services/appsflyer/appsflyer_service.dart';
import 'package:duality/core/services/firebase/firebase_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/referral/referral_service.dart';
import 'package:duality/features/application/data/datasources/app_inner_datasource.dart';
import 'package:duality/features/application/presentation/bloc/app_bloc.dart';
import 'package:duality/features/auth/domain/repositories/google_repository.dart';
import 'package:duality/features/auth/domain/usecases/firebase_login.dart';
import 'package:duality/features/auth/domain/usecases/firebase_login_params.dart';
import 'package:duality/features/auth/presentation/mixins/google_sign_in_mixin.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'welcome_bloc.freezed.dart';

part 'welcome_event.dart';

part 'welcome_state.dart';

@injectable
class WelcomeBloc extends Bloc<WelcomeEvent, WelcomeState> with GoogleSignInMixin {
  final FirebaseService _firebaseService;
  final GoogleRepository _googleRepository;
  final AppInnerDatasource _appInnerDatasource;
  final FirebaseLoginUseCase _firebaseLoginUseCase;
  final LoggerService _loggerService;
  final ReferralService _referralService;
  final AppsFlyerService _appsFlyerService;

  WelcomeBloc(
    this._firebaseService,
    this._firebaseLoginUseCase,
    this._googleRepository,
    this._appInnerDatasource,
    this._loggerService,
    this._referralService,
    this._appsFlyerService,
  ) : super(const _Initial()) {
    on<_WelcomeInitEvent>(_onInit);
    on<_WelcomeGoogleLoginEvent>(_onGoogleLogin);
  }

  FutureOr<void> _onInit(
    _WelcomeInitEvent event,
    Emitter<WelcomeState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    await _firebaseService.firebaseApp();

    // Initialize Google Sign-In with mixin (DRY principle)
    await initializeGoogleSignIn(_googleRepository);

    final bool supportsGoogleAuthenticate = _googleRepository.supportsAuthenticate();
    emit(
      state.copyWith(
        isLoading: false,
        supportsGoogleAuthenticate: supportsGoogleAuthenticate,
      ),
    );
  }

  FutureOr<void> _onGoogleLogin(
    _WelcomeGoogleLoginEvent event,
    Emitter<WelcomeState> emit,
  ) async {
    _loggerService.log('🔥 WelcomeBloc: Starting Google login');
    emit(state.copyWith(isLoading: true));

    // Get stored referral data from AppsFlyer before login
    final referralData = await _appsFlyerService.getStoredReferralData();

    _loggerService.log('📥 WelcomeBloc: Referral data - code: ${referralData.promoCode}, referrer: ${referralData.referrerId}');

    // Create params with referral info
    final params = FirebaseLoginParams(
      scopes: ['email', 'profile'],
      referralCode: referralData.promoCode,
      referrerUserId: referralData.referrerId,
    );

    try {
      final token = await _firebaseLoginUseCase(params);
      _loggerService.log('✅ WelcomeBloc: Login successful, token: $token');
      emit(state.copyWith(isLoading: false));

      // Clear stored referral data after successful login
      // (codes were already sent in login request)
      await _appsFlyerService.clearStoredReferralData();

      _appInnerDatasource.appStream.add(
        const AppEvent.switchNavigation(AppRoutes.main),
      );
      _loggerService.log('🚀 WelcomeBloc: Switched to authorized state');
    } catch (e) {
      final failure = e is Failure ? e : UnknownFailure(error: e);
      _loggerService.log('❌ WelcomeBloc: Login failed - $failure');
      emit(state.copyWith(isLoading: false));
    }
  }
}
