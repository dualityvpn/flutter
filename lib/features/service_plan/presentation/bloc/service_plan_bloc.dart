import 'dart:async';
import 'dart:ui';

import 'package:duality/core/constants/duration_constants.dart';
import 'package:duality/core/enums/vpn_connection_type.dart';
import 'package:duality/core/errors/failure.dart';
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
import 'package:duality/features/service_plan/domain/entities/config_request_entity.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';
import 'package:duality/features/service_plan/domain/entities/vpn_connection_entity.dart';
import 'package:duality/features/service_plan/domain/usecases/connect_vpn.dart';
import 'package:duality/features/service_plan/domain/usecases/get_config_request.dart';
import 'package:duality/features/service_plan/domain/usecases/get_limits.dart';
import 'package:duality/features/service_plan/domain/usecases/init_in_app_purchase.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

part 'service_plan_bloc.freezed.dart';
part 'service_plan_event.dart';
part 'service_plan_state.dart';

@injectable
class ServicePlanBloc extends Bloc<ServicePlanEvent, ServicePlanState> {
  final InternetConnection _internetConnection;
  final GetConfigRequestUseCase _getConfigRequestUseCase;
  final GetLimitsUseCase _getLimitsUseCase;
  final ServersInnerDatasource _serversInnerDatasource;
  final RoutingRepository _routingRepository;
  final LifecycleInnerDatasource _lifecycleInnerDatasource;
  final ConnectVpnUseCase _connectVpnUseCase;
  final VPNInteractor _vpnInteractor;
  final TouchService _touchService;
  final LoadProfileUseCase _loadProfileUseCase;
  final InitInAppPurchaseUseCase _initInAppPurchaseUseCase;
  final PaywallPresentationService _paywallPresentationService;
  final AppReviewService _appReviewService;

  late final StreamSubscription internetSubscription;
  late final StreamSubscription serversSubscription;
  late final StreamSubscription lifecycleSubscription;

  Timer? _connectionTimer;
  bool _isConnectInProgress = false;

  ServicePlanBloc(
    this._internetConnection,
    this._getConfigRequestUseCase,
    this._getLimitsUseCase,
    this._serversInnerDatasource,
    this._routingRepository,
    this._lifecycleInnerDatasource,
    this._connectVpnUseCase,
    this._vpnInteractor,
    this._touchService,
    this._loadProfileUseCase,
    this._initInAppPurchaseUseCase,
    this._paywallPresentationService,
    this._appReviewService,
  ) : super(const _Initial()) {
    // Set up auto-connect after paywall dismissal
    _paywallPresentationService.onPaywallDismissed = () {
      add(const ServicePlanEvent.connect());
    };
    on<_ServicePlanNoInternetEvent>(_onNoInternet);
    on<_ServicePlanHasInternetEvent>(_onHasInternet);
    on<_ServicePlanSwitchMessageEvent>(_onSwitchMessage);
    on<_ServicePlanInitEvent>(_onInit);
    on<_ServicePlanChangeRequestConfigEvent>(_onChangeRequestConfig);
    on<_ServicePlanChangeRoutingPageEvent>(_onChangeRoutingPage);
    on<_ServicePlanConnectEvent>(_onConnect);
    on<_ServicePlanDisconnectEvent>(_onDisconnect);
    on<_ServicePlanUpdateConnectionTimerEvent>(_onUpdateConnectionTimer);
    on<_ServicePlanHideAcceptVpnPrivacyPolicyEvent>(_onHideAcceptVpnPrivacyPolicy);
    on<_UpdateSubscriptionInfoEvent>(_onUpdateSubscriptionInfo);
    on<_ServicePlanVpnStatusChangedEvent>(_onVpnStatusChanged);
    // The screen follows the tunnel for as long as it is open: a state the tunnel reports after
    // a connect or disconnect handler has returned (a teardown that goes on in the background,
    // a restart after a network change, a tunnel that went down) reaches the screen at once,
    // not on the next window focus.
    _vpnInteractor.addListener(_onVpnInteractorChanged);
    internetSubscription = _internetConnection.onStatusChange.listen((status) {
      if (!isClosed) {
        switch (status) {
          case InternetStatus.disconnected:
            add(const _ServicePlanNoInternetEvent());
            break;
          case InternetStatus.connected:
            add(const _ServicePlanHasInternetEvent());
            break;
        }
      }
    });
    serversSubscription = _serversInnerDatasource.onStream.listen((event) {
      if (!isClosed) {
        add(event);
      }
    });
    lifecycleSubscription = _lifecycleInnerDatasource.onStream.listen((event) {
      if (!isClosed && event.state == AppLifecycleState.resumed) {
        add(const _ServicePlanInitEvent());
      }
    });
  }

  FutureOr<void> _onNoInternet(
    _ServicePlanNoInternetEvent event,
    Emitter<ServicePlanState> emit,
  ) async => emit(
    state.copyWith(
      showMessage: true,
      failure: const NoInternetFailure(),
      internetStatus: InternetStatus.disconnected,
    ),
  );

  FutureOr<void> _onHasInternet(
    _ServicePlanHasInternetEvent event,
    Emitter<ServicePlanState> emit,
  ) async {
    final Failure? failure = state.failure is NoInternetFailure ? null : state.failure;
    emit(
      state.copyWith(
        internetStatus: InternetStatus.connected,
        failure: failure,
      ),
    );
  }

  FutureOr<void> _onSwitchMessage(
    _ServicePlanSwitchMessageEvent event,
    Emitter<ServicePlanState> emit,
  ) async => emit(state.copyWith(showMessage: false));

  void _onVpnInteractorChanged() {
    if (!isClosed) {
      add(ServicePlanEvent.vpnStatusChanged(_vpnInteractor.connectionStatus));
    }
  }

  void _onVpnStatusChanged(
    _ServicePlanVpnStatusChangedEvent event,
    Emitter<ServicePlanState> emit,
  ) {
    // A connect in progress ends in _onConnect: the tunnel is up before the connection is
    // validated, and the screen shows "connecting" until then.
    if (_isConnectInProgress) return;
    switch (event.status) {
      case ConnectionStatusConnected(info: final info):
        if (state.vpnConnectionType == VpnConnectionType.connected) return;
        _startConnectionTimer();
        emit(
          state.copyWith(
            isLoading: false,
            vpnConnectionType: VpnConnectionType.connected,
            vpnConnectionEntity: VpnConnectionEntity(duration: DateTime.now().difference(info.connectedDate)),
          ),
        );
      case ConnectionStatusConnecting():
        // A tunnel that restarts by itself (another network, a crash of the core) stays
        // "connected" on the screen, as on Android; the timer keeps its start.
        if (state.vpnConnectionType == VpnConnectionType.connected) return;
        emit(state.copyWith(vpnConnectionType: VpnConnectionType.connecting));
      case ConnectionStatusDisconnecting():
        emit(state.copyWith(vpnConnectionType: VpnConnectionType.disconnecting));
      case ConnectionStatusDisconnected():
        if (state.vpnConnectionType == VpnConnectionType.disconnected) return;
        _stopConnectionTimer();
        emit(
          state.copyWith(
            isLoading: false,
            vpnConnectionType: VpnConnectionType.disconnected,
            vpnConnectionEntity: null,
          ),
        );
    }
  }

  Future<void> _onInit(
    _ServicePlanInitEvent event,
    Emitter<ServicePlanState> emit,
  ) async {
    final VpnConnectionType vpnConnectionType = state.vpnConnectionType;
    emit(state.copyWith(isLoading: true));

    try {
      final (
        ConfigRequestEntity? configRequestEntity,
        LimitsEntity limits,
        AppRoutes routingPage,
        ProfileEntity profileEntity,
        void _,
      ) = await (
        _getConfigRequestUseCase(vpnConnectionType),
        _getLimitsUseCase(null),
        _routingRepository.get(),
        _loadProfileUseCase(null),
        _touchService.init(),
      ).wait;

      unawaited(_initInAppPurchaseUseCase(null));

      // 🔧 CRITICAL FIX: Sync with VPNInteractor's actual status on initialization
      // This prevents UI/state mismatch when VPNInteractor already has connected status
      // Get current VPN status
      final ConnectionStatus actualVpnStatus = _vpnInteractor.connectionStatus;
      debugPrint('🔄 ServicePlanBloc Init: Current VPN status: ${actualVpnStatus.name}');

      final (syncedVpnConnectionType, initialVpnConnectionEntity) = switch (actualVpnStatus) {
        ConnectionStatusConnected(info: final info) => (
          VpnConnectionType.connected,
          // Use persisted connectedDate from native (restored from SharedPreferences)
          () {
            final duration = DateTime.now().difference(info.connectedDate);
            debugPrint('🕐 ServicePlanBloc Init: Connection time restored - connectedDate: ${info.connectedDate}, duration: ${duration.inSeconds}s');
            return VpnConnectionEntity(duration: duration);
          }(),
        ),
        ConnectionStatusConnecting() => (VpnConnectionType.connecting, null),
        ConnectionStatusDisconnecting() => (
          VpnConnectionType.disconnecting,
          null,
        ),
        ConnectionStatusDisconnected() => (
          VpnConnectionType.disconnected,
          null,
        ),
      };

      // A connect in progress finishes in _onConnect, Init must not replace its state
      if (_isConnectInProgress) {
        emit(
          state.copyWith(
            configEntity: configRequestEntity,
            limits: limits,
            routingPage: routingPage,
            profile: profileEntity,
          ),
        );
        return;
      }

      // Start timer if already connected
      if (syncedVpnConnectionType == VpnConnectionType.connected) {
        _startConnectionTimer();
      }

      emit(
        state.copyWith(
          configEntity: configRequestEntity,
          limits: limits,
          isLoading: false,
          routingPage: routingPage,
          profile: profileEntity,
          vpnConnectionType: syncedVpnConnectionType,
          vpnConnectionEntity: initialVpnConnectionEntity,
        ),
      );

    } catch (e) {
      final failure = e is Failure ? e : UnknownFailure(error: e);
      emit(
        state.copyWith(
          isLoading: false,
          failure: failure,
          showMessage: true,
        ),
      );
    }
  }

  FutureOr<void> _onChangeRequestConfig(
    _ServicePlanChangeRequestConfigEvent event,
    Emitter<ServicePlanState> emit,
  ) async => emit(state.copyWith(configEntity: event.requestConfig));

  FutureOr<void> _onChangeRoutingPage(
    _ServicePlanChangeRoutingPageEvent event,
    Emitter<ServicePlanState> emit,
  ) async => emit(state.copyWith(routingPage: event.route));

  FutureOr<void> _onConnect(
    _ServicePlanConnectEvent event,
    Emitter<ServicePlanState> emit,
  ) async {
    final ConfigRequestEntity? configEntity = state.configEntity;
    if (configEntity == null) {
      return;
    }
    emit(
      state.copyWith(
        isLoading: true,
        vpnConnectionType: VpnConnectionType.connecting,
      ),
    );

    _isConnectInProgress = true;
    try {
      await _connectVpnUseCase(configEntity.toModel());

      if (!emit.isDone) {
        final connectionInfo = _vpnInteractor.connectionStatus.connectionInfo;
        final vpnConnectionEntity = connectionInfo != null
            ? VpnConnectionEntity(duration: DateTime.now().difference(connectionInfo.connectedDate))
            : const VpnConnectionEntity(duration: Duration.zero);

        _startConnectionTimer();
        emit(
          state.copyWith(
            isLoading: false,
            vpnConnectionType: VpnConnectionType.connected,
            vpnConnectionEntity: vpnConnectionEntity,
          ),
        );
        // Only a connection started by the user counts, a restored one does not
        unawaited(_appReviewService.onVpnConnected());
      }
    } on TrafficNotAvailableFailure catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          failure: e,
          vpnConnectionType: VpnConnectionType.disconnected,
        ),
      );
      unawaited(_paywallPresentationService.showTrafficExhaustedPaywall());
    } on NoVpnPrivacyPolicyFailure catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          showAcceptVpnPrivacyPolicyPage: true,
          failure: e,
          vpnConnectionType: VpnConnectionType.disconnected,
        ),
      );
    } on ConnectionValidationException catch (e) {
      // Touch validation failed - connection was disconnected automatically
      if (!emit.isDone) {
        emit(
          state.copyWith(
            isLoading: false,
            vpnConnectionType: VpnConnectionType.disconnected,
            failure: const MessageFailure(
              'Unable to verify VPN connection. Please check your internet and try again.',
            ),
            showMessage: true,
          ),
        );
      }
    } on ConnectionTimeoutException catch (e) {
      // Connection attempt timed out
      if (!emit.isDone) {
        emit(
          state.copyWith(
            isLoading: false,
            vpnConnectionType: VpnConnectionType.disconnected,
            failure: MessageFailure(
              'Connection timed out after ${e.timeout.inSeconds} seconds. Please try again.',
            ),
            showMessage: true,
          ),
        );
      }
    } on ConnectionCancelledException {
      // The user disconnected during the connect: nothing went wrong, no message
      if (!emit.isDone) {
        emit(
          state.copyWith(
            isLoading: false,
            vpnConnectionType: VpnConnectionType.disconnected,
          ),
        );
      }
    } on AppBackgroundException catch (e) {
      // Connection cancelled due to app backgrounding
      if (!emit.isDone) {
        emit(
          state.copyWith(
            isLoading: false,
            vpnConnectionType: VpnConnectionType.disconnected,
            failure: const MessageFailure(
              'Connection cancelled - app was backgrounded',
            ),
            showMessage: true,
          ),
        );
      }
    } on Failure catch (e) {
      // Other Failure types
      emit(
        state.copyWith(
          isLoading: false,
          failure: e,
          showMessage: true,
          vpnConnectionType: VpnConnectionType.disconnected,
        ),
      );
    } catch (e) {
      // Generic error
      if (!emit.isDone) {
        emit(
          state.copyWith(
            isLoading: false,
            vpnConnectionType: VpnConnectionType.disconnected,
            failure: MessageFailure(e.toString()),
            showMessage: true,
          ),
        );
      }
    } finally {
      _isConnectInProgress = false;
    }
  }

  FutureOr<void> _onDisconnect(
    _ServicePlanDisconnectEvent event,
    Emitter<ServicePlanState> emit,
  ) async {
    emit(
      state.copyWith(
        isLoading: true,
        vpnConnectionType: VpnConnectionType.disconnecting,
      ),
    );
    await _vpnInteractor.disconnect();
    _stopConnectionTimer();
    emit(
      state.copyWith(
        isLoading: false,
        vpnConnectionType: VpnConnectionType.disconnected,
        vpnConnectionEntity: null,
      ),
    );
  }

  void _startConnectionTimer() {
    _stopConnectionTimer(); // Stop any existing timer
    _connectionTimer = Timer.periodic(DurationConstants.servicePlanUpdateConnection, (timer) {
      if (!isClosed) {
        add(const _ServicePlanUpdateConnectionTimerEvent());
      }
    });
  }

  void _stopConnectionTimer() {
    _connectionTimer?.cancel();
    _connectionTimer = null;
  }

  FutureOr<void> _onUpdateConnectionTimer(
    _ServicePlanUpdateConnectionTimerEvent event,
    Emitter<ServicePlanState> emit,
  ) async {
    // Debug: Log current VPN status
    final actualStatus = _vpnInteractor.connectionStatus;
    debugPrint('Timer update - VPN Status: ${actualStatus.name}, isConnected: ${actualStatus.isConnected}');

    if (state.vpnConnectionType == VpnConnectionType.connected) {
      if (actualStatus is ConnectionStatusDisconnected) {
        debugPrint('Timer update - VPN is disconnected, stopping timer');
        _stopConnectionTimer();
        emit(
          state.copyWith(
            vpnConnectionType: VpnConnectionType.disconnected,
            vpnConnectionEntity: null,
          ),
        );
        return;
      }

      final connectionInfo = actualStatus.connectionInfo;
      if (connectionInfo != null) {
        final duration = DateTime.now().difference(
          connectionInfo.connectedDate,
        );
        debugPrint('Timer update - Duration: ${duration.inSeconds}s');
        final vpnConnectionEntity = VpnConnectionEntity(
          duration: duration,
          speed: state.vpnConnectionEntity?.speed ?? 0,
          ping: state.vpnConnectionEntity?.ping ?? 0,
        );
        emit(state.copyWith(vpnConnectionEntity: vpnConnectionEntity));
      } else {
        debugPrint('Timer update - No connection info available');
      }
    } else {
      debugPrint(
        'Timer update - Not in connected state: ${state.vpnConnectionType}, stopping timer',
      );
      // Stop the timer if we're no longer connected
      _stopConnectionTimer();
    }
  }

  FutureOr<void> _onHideAcceptVpnPrivacyPolicy(
    _ServicePlanHideAcceptVpnPrivacyPolicyEvent event,
    Emitter<ServicePlanState> emit,
  ) async => emit(state.copyWith(showAcceptVpnPrivacyPolicyPage: false));

  FutureOr<void> _onUpdateSubscriptionInfo(
    _UpdateSubscriptionInfoEvent event,
    Emitter<ServicePlanState> emit,
  ) async {
    print('🔥 ServicePlanBloc: _onUpdateSubscriptionInfo');
    final shouldUpdateSubscriptionInfo = state.shouldUpdateSubscriptionInfo;
    if (shouldUpdateSubscriptionInfo) {
      emit(state.copyWith(shouldUpdateSubscriptionInfo: !shouldUpdateSubscriptionInfo));
      return;
    }
    emit(state.copyWith(isLoading: true, shouldUpdateSubscriptionInfo: !shouldUpdateSubscriptionInfo));

    try {
      final (
        LimitsEntity limitsEntity,
        ProfileEntity profileEntity,
      ) = await (
        _getLimitsUseCase(null),
        _loadProfileUseCase(null),
      ).wait;

      emit(
        state.copyWith(
          limits: limitsEntity,
          profile: profileEntity,
          isLoading: false,
        ),
      );
    } catch (e) {
      // If fetching fails, just set loading to false without updating data
      emit(state.copyWith(isLoading: false));
    }
  }

  @override
  void onChange(Change<ServicePlanState> change) {
    super.onChange(change);
    _notifyAppReviewService(change);
  }

  /// Reports a failed connection attempt to [AppReviewService]:
  /// connecting -> disconnected with a failure is a connection error.
  /// A successful connection is reported from [_onConnect].
  void _notifyAppReviewService(Change<ServicePlanState> change) {
    if (change.currentState.vpnConnectionType != VpnConnectionType.connecting) {
      return;
    }

    final ServicePlanState nextState = change.nextState;
    // Accepting the VPN privacy policy is a regular first-run step, not a connection error
    if (nextState.vpnConnectionType == VpnConnectionType.disconnected &&
        nextState.failure != null &&
        nextState.failure is! NoVpnPrivacyPolicyFailure) {
      _appReviewService.onVpnConnectionFailed();
    }
  }

  @override
  Future<void> close() async {
    _vpnInteractor.removeListener(_onVpnInteractorChanged);
    _stopConnectionTimer();
    await internetSubscription.cancel();
    await serversSubscription.cancel();
    await lifecycleSubscription.cancel();
    return super.close();
  }

}
