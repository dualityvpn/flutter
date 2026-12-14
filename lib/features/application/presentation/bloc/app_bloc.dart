import 'dart:async';
import 'dart:ui';

import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/services/appsflyer/appsflyer_service.dart';
import 'package:duality/core/services/fcm/app_fcm.dart';
import 'package:duality/core/services/install_source/install_source_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/referral/referral_service.dart';
import 'package:duality/features/application/data/datasources/app_inner_datasource.dart';
import 'package:duality/features/application/domain/repositories/locale_repository.dart';
import 'package:duality/features/application/domain/usecases/init_app.dart';
import 'package:duality/features/application/presentation/bloc/app_effect.dart';
import 'package:duality/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:duality/features/profile/domain/usecases/logout.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'app_bloc.freezed.dart';
part 'app_event.dart';
part 'app_state.dart';

@injectable
class AppBloc extends Bloc<AppEvent, AppState> {
  final InitAppUseCase _initAppUseCase;
  final AppInnerDatasource _appInnerDatasource;
  final DashboardRepository _dashboardRepository;
  final LogoutUseCase _logoutUseCase;
  final AppFCM _appFCM;
  final LocaleRepository _localeRepository;
  final AppsFlyerService _appsFlyerService;
  final ReferralService _referralService;
  final InstallSourceService _installSourceService;
  final LoggerService _loggerService;

  late final StreamSubscription routerSubscription;

  AppBloc(
    this._initAppUseCase,
    this._appInnerDatasource,
    this._dashboardRepository,
    this._logoutUseCase,
    this._appFCM,
    this._localeRepository,
    this._appsFlyerService,
    this._referralService,
    this._installSourceService,
    this._loggerService,
  ) : super(const _Initial()) {
    on<_AppInitEvent>(_onInit);
    on<_AppSwitchNavigationEvent>(_onSwitchNavigation);
    on<_AppChangeLocaleEvent>(_onChangeLocale);
    on<_AppLogoutEvent>(_onAppLogout);
    on<_InitializeAuthenticatedAppEvent>(_onInitializeAuthenticatedApp);
    routerSubscription = _appInnerDatasource.onStream.listen((event) {
      if (!isClosed) {
        add(event);
      }
    });
  }

  FutureOr<void> _onInit(
    _AppInitEvent event,
    Emitter<AppState> emit,
  ) async {
    // Initialize AppsFlyer BEFORE authentication to capture referral data early. Attribution
    // must never keep the app from starting: where it fails the service has logged it and the
    // app goes on without it. (On Windows it is not attempted: AppsFlyerConfig.sdkAvailable.)
    _appsFlyerService.setUserConsent(true);
    try {
      await _appsFlyerService.initialize();
    } on Object {
      // Logged by AppsFlyerService.
    }

    try {
      final (AppRoutes route, Locale locale) = await _initAppUseCase.call(null);
      // Which screen the app opens on: tells from the log whether a session was restored.
      _loggerService.log('launch: first screen ${route.name}');
      emit(state.copyWith(locale: locale));
      add(AppEvent.switchNavigation(route));
    } catch (e) {
      // On error, stay in initial state
    }
  }

  FutureOr<void> _onSwitchNavigation(
    _AppSwitchNavigationEvent event,
    Emitter<AppState> emit,
  ) async {
    if (event.initialLocation == AppRoutes.main) {
      // Skip dashboard/notification screen for APK users (no Play Store billing)
      final bool isApk = await _installSourceService.isInstalledFromApk();
      final bool dashboardVisited = isApk || await _dashboardRepository.get();
      final AppRoutes route = dashboardVisited ? event.initialLocation : AppRoutes.dashboard;
      emit(state.copyWith(appEffect: Navigate(route)));
      _initAuthenticatedApp(skipFcm: isApk);
      return;
    }
    emit(state.copyWith(appEffect: Navigate(event.initialLocation)));
  }

  FutureOr<void> _onChangeLocale(
    _AppChangeLocaleEvent event,
    Emitter<AppState> emit,
  ) async {
    await _localeRepository.saveLocale(event.locale);
    emit(state.copyWith(locale: event.locale));
  }

  FutureOr<void> _onAppLogout(
    _AppLogoutEvent event,
    Emitter<AppState> emit,
  ) async => await _logoutUseCase.call(null);

  FutureOr<void> _onInitializeAuthenticatedApp(
    _InitializeAuthenticatedAppEvent event,
    Emitter<AppState> emit,
  ) async => emit(state.copyWith(appEffect: const SubscribeToPushNotifications()));

  Future<void> _initAuthenticatedApp({bool skipFcm = false}) async {
    if (!skipFcm) {
      await _appFCM.initialize();
    }

    // Apply any stored referral codes from AppsFlyer attribution
    // This handles the case where user was already authenticated when receiving attribution
    try {
      final bool applied = await _referralService.applyStoredReferralCode();
      if (applied) {
        if (kDebugMode) {
          print('✅ Stored referral codes applied successfully');
        }
      }
    } catch (e) {
      // Error already logged in ReferralService, codes are cleared
      // User will see error through logger/toast mechanism
      if (kDebugMode) {
        print('❌ Failed to apply stored referral codes: $e');
      }
    }

    if (!isClosed) {
      add(const AppEvent.initializeAuthenticatedApp());
    }
  }

  @override
  Future<void> close() async {
    await routerSubscription.cancel();
    return super.close();
  }
}
