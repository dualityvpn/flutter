import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/services/appsflyer/appsflyer_service.dart';
import 'package:duality/core/services/fcm/app_fcm.dart';
import 'package:duality/core/services/install_source/install_source_service.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/core/services/referral/referral_service.dart';
import 'package:duality/features/application/data/datasources/app_inner_datasource.dart';
import 'package:duality/features/application/domain/repositories/locale_repository.dart';
import 'package:duality/features/application/domain/usecases/init_app.dart';
import 'package:duality/features/application/presentation/bloc/app_bloc.dart';
import 'package:duality/features/application/presentation/bloc/app_effect.dart';
import 'package:duality/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:duality/features/profile/domain/usecases/logout.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockInitApp extends Mock implements InitAppUseCase {}

class _MockDashboard extends Mock implements DashboardRepository {}

class _MockLogout extends Mock implements LogoutUseCase {}

class _MockFcm extends Mock implements AppFCM {}

class _MockLocale extends Mock implements LocaleRepository {}

class _MockAppsFlyer extends Mock implements AppsFlyerService {}

class _MockReferral extends Mock implements ReferralService {}

class _MockInstallSource extends Mock implements InstallSourceService {}

class _MockLogger extends Mock implements LoggerService {}

/// The launch of the app: the spinner gives way to the first screen.
void main() {
  late _MockInitApp initApp;
  late _MockAppsFlyer appsFlyer;
  late AppBloc bloc;

  setUp(() {
    initApp = _MockInitApp();
    appsFlyer = _MockAppsFlyer();
    when(() => initApp.call(null)).thenAnswer((_) async => (AppRoutes.welcome, const Locale('en')));
    bloc = AppBloc(
      initApp,
      AppInnerDatasource(),
      _MockDashboard(),
      _MockLogout(),
      _MockFcm(),
      _MockLocale(),
      appsFlyer,
      _MockReferral(),
      _MockInstallSource(),
      _MockLogger(),
    );
  });

  tearDown(() => bloc.close());

  test('a failing attribution SDK does not keep the app on the spinner', () async {
    // On Windows the AppsFlyer plugin has no implementation: initialize() throws.
    when(() => appsFlyer.initialize()).thenThrow(MissingPluginException('No implementation found'));

    bloc.add(const AppEvent.init());

    await expectLater(
      bloc.stream.map((state) => state.appEffect),
      emitsThrough(const AppEffect.navigate(AppRoutes.welcome)),
    );
    verify(() => initApp.call(null)).called(1);
  });

  test('with attribution working, the app starts as before', () async {
    when(() => appsFlyer.initialize()).thenAnswer((_) async {});

    bloc.add(const AppEvent.init());

    await expectLater(
      bloc.stream.map((state) => state.appEffect),
      emitsThrough(const AppEffect.navigate(AppRoutes.welcome)),
    );
  });
}
