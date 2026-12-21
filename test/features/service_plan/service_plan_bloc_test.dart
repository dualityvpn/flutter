import 'dart:async';

import 'package:dartz/dartz.dart' show Right;
import 'package:duality/core/enums/vpn_connection_type.dart';
import 'package:duality/core/exceptions/vpn_exceptions.dart';
import 'package:duality/core/navigation/app_routes.dart';
import 'package:duality/core/services/app_review/app_review_service.dart';
import 'package:duality/core/services/location/touch_service.dart';
import 'package:duality/core/services/paywall/paywall_presentation_service.dart';
import 'package:duality/core/services/vpn/vpn_interactor.dart';
import 'package:duality/features/application/data/datasources/lifecycle_inner_datasource.dart';
import 'package:duality/features/profile/domain/entities/limits_entity.dart';
import 'package:duality/features/profile/domain/entities/profile_entity.dart';
import 'package:duality/features/profile/domain/usecases/load_profile.dart';
import 'package:duality/features/routing/domain/repositories/routing_repository.dart';
import 'package:duality/features/servers/data/datasources/inner/servers_inner_datasource.dart';
import 'package:duality/features/service_plan/data/models/config_request.dart';
import 'package:duality/features/service_plan/domain/entities/config_request_entity.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';
import 'package:duality/features/service_plan/domain/usecases/connect_vpn.dart';
import 'package:duality/features/service_plan/domain/usecases/get_config_request.dart';
import 'package:duality/features/service_plan/domain/usecases/get_limits.dart';
import 'package:duality/features/service_plan/domain/usecases/init_in_app_purchase.dart';
import 'package:duality/features/service_plan/presentation/bloc/service_plan_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:mocktail/mocktail.dart';

class MockInternetConnection extends Mock implements InternetConnection {}

class MockGetConfigRequestUseCase extends Mock implements GetConfigRequestUseCase {}

class MockGetLimitsUseCase extends Mock implements GetLimitsUseCase {}

class MockRoutingRepository extends Mock implements RoutingRepository {}

class MockConnectVpnUseCase extends Mock implements ConnectVpnUseCase {}

class MockVPNInteractor extends Mock implements VPNInteractor {}

class MockTouchService extends Mock implements TouchService {}

class MockLoadProfileUseCase extends Mock implements LoadProfileUseCase {}

class MockInitInAppPurchaseUseCase extends Mock implements InitInAppPurchaseUseCase {}

class MockPaywallPresentationService extends Mock implements PaywallPresentationService {}

class MockAppReviewService extends Mock implements AppReviewService {}

class MockConfigRequestEntity extends Mock implements ConfigRequestEntity {}

class MockConfigRequest extends Mock implements ConfigRequest {}

class MockLimitsEntity extends Mock implements LimitsEntity {}

class MockProfileEntity extends Mock implements ProfileEntity {}

void main() {
  group('ServicePlanBloc', () {
    late MockGetConfigRequestUseCase mockGetConfigRequestUseCase;
    late MockConnectVpnUseCase mockConnectVpnUseCase;
    late MockVPNInteractor mockVpnInteractor;
    late ServicePlanBloc bloc;
    VoidCallback? vpnListener;

    /// The interactor reports a new tunnel state, as VPNInteractor does through notifyListeners.
    void tunnelReports(ConnectionStatus status) {
      when(() => mockVpnInteractor.connectionStatus).thenReturn(status);
      vpnListener!();
    }

    final configEntity = MockConfigRequestEntity();
    final configRequest = MockConfigRequest();
    final connected = ConnectionStatusFactory.connected(
      VpnConnectionInfo(connectedDate: DateTime.now()),
    );

    setUpAll(() {
      registerFallbackValue(VpnConnectionType.disconnected);
      registerFallbackValue(configRequest);
    });

    setUp(() {
      final mockInternetConnection = MockInternetConnection();
      final mockGetLimitsUseCase = MockGetLimitsUseCase();
      final mockRoutingRepository = MockRoutingRepository();
      final mockTouchService = MockTouchService();
      final mockLoadProfileUseCase = MockLoadProfileUseCase();
      final mockInitInAppPurchaseUseCase = MockInitInAppPurchaseUseCase();
      final mockAppReviewService = MockAppReviewService();
      mockGetConfigRequestUseCase = MockGetConfigRequestUseCase();
      mockConnectVpnUseCase = MockConnectVpnUseCase();
      mockVpnInteractor = MockVPNInteractor();

      when(() => mockInternetConnection.onStatusChange).thenAnswer((_) => const Stream.empty());
      when(() => mockGetConfigRequestUseCase(any())).thenAnswer((_) async => configEntity);
      when(() => mockGetLimitsUseCase(null)).thenAnswer((_) async => MockLimitsEntity());
      when(() => mockRoutingRepository.get()).thenAnswer((_) async => AppRoutes.routingFirst);
      when(() => mockLoadProfileUseCase(null)).thenAnswer((_) async => MockProfileEntity());
      when(() => mockTouchService.init()).thenAnswer((_) async {});
      when(() => mockInitInAppPurchaseUseCase(null)).thenAnswer((_) async => const Right(null));
      when(() => configEntity.toModel()).thenReturn(configRequest);
      when(() => mockConnectVpnUseCase(any())).thenAnswer((_) async {});
      when(() => mockVpnInteractor.connectionStatus).thenReturn(ConnectionStatusFactory.disconnected);
      when(() => mockVpnInteractor.addListener(any())).thenAnswer((invocation) {
        vpnListener = invocation.positionalArguments.first as VoidCallback;
      });
      when(() => mockAppReviewService.onVpnConnected()).thenAnswer((_) async {});

      bloc = ServicePlanBloc(
        mockInternetConnection,
        mockGetConfigRequestUseCase,
        mockGetLimitsUseCase,
        ServersInnerDatasource(),
        mockRoutingRepository,
        LifecycleInnerDatasource(),
        mockConnectVpnUseCase,
        mockVpnInteractor,
        mockTouchService,
        mockLoadProfileUseCase,
        mockInitInAppPurchaseUseCase,
        MockPaywallPresentationService(),
        mockAppReviewService,
      );
    });

    tearDown(() async {
      await bloc.close();
    });

    Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 10));

    test('init on resume during a connect keeps the connecting state', () async {
      final connectFinished = Completer<void>();
      when(() => mockConnectVpnUseCase(any())).thenAnswer((_) => connectFinished.future);

      bloc.add(const ServicePlanEvent.init());
      await settle();

      bloc.add(const ServicePlanEvent.connect());
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.connecting);

      bloc.add(const ServicePlanEvent.init());
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.connecting);

      when(() => mockVpnInteractor.connectionStatus).thenReturn(connected);
      connectFinished.complete();
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.connected);
    });

    test('init after a connect syncs with the VPN status again', () async {
      bloc.add(const ServicePlanEvent.init());
      await settle();
      bloc.add(const ServicePlanEvent.connect());
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.connected);

      bloc.add(const ServicePlanEvent.init());
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.disconnected);
    });

    test('timer update shows disconnected when the VPN was stopped outside the app', () async {
      when(() => mockVpnInteractor.connectionStatus).thenReturn(connected);
      bloc.add(const ServicePlanEvent.init());
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.connected);

      when(() => mockVpnInteractor.connectionStatus).thenReturn(ConnectionStatusFactory.disconnected);
      bloc.add(const ServicePlanEvent.updateConnectionTimer());
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.disconnected);
      expect(bloc.state.vpnConnectionEntity, isNull);
    });

    test('timer update keeps connected while the VPN reconnects', () async {
      when(() => mockVpnInteractor.connectionStatus).thenReturn(connected);
      bloc.add(const ServicePlanEvent.init());
      await settle();

      when(() => mockVpnInteractor.connectionStatus).thenReturn(ConnectionStatusFactory.connecting);
      bloc.add(const ServicePlanEvent.updateConnectionTimer());
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.connected);
    });

    test('pressing disconnect shows "disconnecting" before the tunnel has answered', () async {
      final disconnected = Completer<void>();
      when(() => mockVpnInteractor.disconnect()).thenAnswer((_) => disconnected.future);
      tunnelReports(connected);
      await settle();

      bloc.add(const ServicePlanEvent.disconnect());
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.disconnecting);

      disconnected.complete();
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.disconnected);
    });

    test('a state the tunnel reports after the handler returned reaches the screen without a focus change', () async {
      tunnelReports(connected);
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.connected);

      tunnelReports(ConnectionStatusFactory.disconnected);
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.disconnected);
      expect(bloc.state.vpnConnectionEntity, isNull);
    });

    test('a tunnel started elsewhere goes connecting, then connected, without a focus change', () async {
      tunnelReports(ConnectionStatusFactory.connecting);
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.connecting);

      tunnelReports(connected);
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.connected);
      expect(bloc.state.vpnConnectionEntity, isNotNull);
    });

    test('while a connect is being validated, tunnel reports do not end it early', () async {
      final connectFinished = Completer<void>();
      when(() => mockConnectVpnUseCase(any())).thenAnswer((_) => connectFinished.future);
      bloc.add(const ServicePlanEvent.init());
      await settle();
      bloc.add(const ServicePlanEvent.connect());
      await settle();

      tunnelReports(connected); // the tunnel is up, the connection not yet validated
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.connecting);

      connectFinished.complete();
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.connected);
    });

    test('a disconnect during the connect ends it as disconnected, without a message', () async {
      when(() => mockConnectVpnUseCase(any())).thenThrow(ConnectionCancelledException('cancelled'));
      bloc.add(const ServicePlanEvent.init());
      await settle();

      bloc.add(const ServicePlanEvent.connect());
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.disconnected);
      expect(bloc.state.isLoading, isFalse);
      expect(bloc.state.failure, isNull);
    });

    test('a tunnel that restarts by itself stays connected on the screen', () async {
      tunnelReports(connected);
      await settle();
      tunnelReports(ConnectionStatusFactory.connecting);
      await settle();
      expect(bloc.state.vpnConnectionType, VpnConnectionType.connected);
    });
  });
}
