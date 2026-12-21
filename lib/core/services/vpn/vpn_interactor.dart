import 'dart:async';

import 'package:duality/core/di/injectable.dart';
import 'package:duality/core/exceptions/vpn_exceptions.dart';
import 'package:duality/core/services/vpn/reporting/vpn_error_reporting_service.dart';
import 'package:duality/core/services/vpn/status/vpn_status_manager.dart';
import 'package:duality/core/services/vpn/tunnel/tunnel_platform.dart';
import 'package:duality/core/services/vpn/validation/connection_validation_service.dart';
import 'package:duality/core/services/vpn/validation/vpn_validation_service.dart';
import 'package:duality/core/utils/async_utils.dart';
// import 'package:duality/models/models.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';

import 'package:duality/core/services/vpn/vpn_logger.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

enum StateApp {
  active,
  background,
  inactive,
}

class VPNInteractor extends ChangeNotifier {
  final TunnelPlatform _tunnel;
  late final VPNStatusManager _statusManager;
  late final VPNValidationService _validationService;
  late final VpnLogger _logger;

  // Lazy getters for services that depend on DI being initialized
  ConnectionValidationService get _connectionValidationService =>
      getIt<ConnectionValidationService>();

  VpnErrorReportingService get _errorReportingService =>
      getIt<VpnErrorReportingService>();

  VPNInteractor(this._tunnel) {
    _logger = VpnLogger();
    _statusManager = VPNStatusManager(_tunnel, logger: _logger);
    _validationService = VPNValidationServiceImpl(logger: _logger);

    _initializeServices();
  }

  void _initializeServices() {
    _logger
        .init()
        .then((_) {
          debugPrint('VPN services initialized successfully');
          _statusManager.startListening();

          // Listen to status changes from manager
          _statusManager.statusStream.listen((status) {
            _logger.logVpn('VPN status updated: ${status.name}');
            _connectionStatus = status;
            notifyListeners();
          });

          // Force check status on initialization to ensure we have the real state
          Future.delayed(const Duration(milliseconds: 100), () {
            forceStatusUpdate();
          });

          _setupAppLifecycleListener();
        })
        .catchError((error) {
          debugPrint('Failed to initialize VPN services: $error');
        });
  }

  StateApp _stateApp = StateApp.active;
  ConnectionStatus _connectionStatus = ConnectionStatusFactory.disconnected;

  /// Fails with [ConnectionCancelledException] when [disconnect] is called during the connect
  /// that set it.
  Completer<void>? _connectCancel;

  StateApp get stateApp => _stateApp;
  ConnectionStatus get connectionStatus => _connectionStatus;

  void _setupAppLifecycleListener() {
    WidgetsBinding.instance.addObserver(
      _VpnLifecycleObserver(
        onStateChange: (state) {
          switch (state) {
            case AppLifecycleState.resumed:
              _stateApp = StateApp.active;
              debugPrint('App resumed - checking VPN status');
              _logger.logVpn('App resumed - simple status check');
              restoreStateFromBackground();
              break;

            case AppLifecycleState.paused:
            case AppLifecycleState.inactive:
            case AppLifecycleState.hidden:
              _stateApp = StateApp.background;
              debugPrint('App backgrounded - reducing VPN monitoring');
              _logger.logVpn('App backgrounded - VPN continues running');
              saveCurrentState();
              break;

            case AppLifecycleState.detached:
              _stateApp = StateApp.background;
              debugPrint('App detached - VPN service continues');
              _logger.logVpn(
                'App detached - VPN service continues in background',
              );
              break;
          }
          notifyListeners();
        },
      ),
    );
  }

  void updateStateApp(StateApp newState) {
    _stateApp = newState;
    notifyListeners();
  }

  Future<void> connect(ConfigWithOutbound config) async {
    _connectionStatus = ConnectionStatusFactory.connecting;
    notifyListeners();

    // Reset connection time for new connection attempt
    _statusManager.resetConnectionTime();

    _logger.logVpn('Starting VPN connection process');

    final Completer<void> cancel = Completer<void>();
    // A disconnect before the race below has started is seen by the race, not reported unhandled
    cancel.future.ignore();
    _connectCancel = cancel;

    try {
      // Start native VPN connection
      await _tunnel.connect(config);

      _logger.logVpn('VPN connection request sent to native');

      // Race 3 concurrent tasks with 30s timeout (matching iOS behavior)
      await waitUntilOneOfTasksFinishedWithTimer(
        timeout: const Duration(seconds: 30),
        task1: () async {
          // Task 1: Wait for VPN connected status + validate with touch
          _logger.logVpn('Task 1: Waiting for VPN connected status');
          await _waitForVpnConnectedStatus();

          _logger.logVpn('VPN status is connected, starting touch validation');

          try {
            // CRITICAL: Touch validation with 10s timeout
            // Increased from 5s to 10s to allow for slower networks and DNS resolution
            await _connectionValidationService.validateConnection(
              timeout: const Duration(seconds: 10),
              configId: config.configId,
            );

            _logger.logVpn('Touch validation successful');

            // Success - set connected status with current timestamp
            _connectionStatus = ConnectionStatusFactory.connected(
              VpnConnectionInfo(connectedDate: DateTime.now()),
            );
            notifyListeners();

            _logger.logVpn('Connection fully established and validated');
          } catch (e) {
            // Touch validation failed - send error report if we have configId
            _logger.logVpn(
              'Touch validation failed: $e',
              level: 'ERROR',
            );

            if (config.configId != null) {
              try {
                await _errorReportingService.sendConnectionError(
                  configId: config.configId!,
                  description: 'timeout from touch request',
                );
                _logger.logVpn('Error report sent to backend');
              } catch (reportError) {
                _logger.logVpn(
                  'Failed to send error report: $reportError',
                  level: 'ERROR',
                );
              }
            }

            throw ConnectionValidationException(
              'Touch validation failed: $e',
            );
          }
        },
        task2: () async {
          // Task 2: Monitor app state and cancel if backgrounded or disconnected
          _logger.logVpn('Task 2: Monitoring app state');
          await Future.any([_monitorAppStateForBackground(), cancel.future]);
        },
      );

      _logger.logVpn('Connection process completed successfully');
    } on PlatformException catch (e) {
      _logger.logVpn(
        'Platform exception during connection: ${e.message}',
        level: 'ERROR',
      );

      await _disconnectTunnel();
      throw Exception('VPN connection failed: ${e.message}');
    } on ConnectionCancelledException {
      // The disconnect that cancelled the connect takes the tunnel down
      _logger.logVpn('VPN connection cancelled by a disconnect');
      rethrow;
    } catch (e) {
      _logger.logVpn('VPN connection failed: $e', level: 'ERROR');

      // Any error - disconnect and cleanup
      await _disconnectTunnel();
      rethrow;
    } finally {
      if (identical(_connectCancel, cancel)) {
        _connectCancel = null;
      }
    }
  }

  /// Force status update using status manager
  Future<void> forceStatusUpdate() async {
    debugPrint('🔄 Force status update requested');
    final newStatus = await _statusManager.getCurrentStatus();
    _connectionStatus = newStatus;
    notifyListeners();
    debugPrint('🔄 Status updated to: ${newStatus.name}');

    // Log connection time if connected
    if (newStatus.isConnected && newStatus.connectionInfo != null) {
      final duration = DateTime.now().difference(newStatus.connectionInfo!.connectedDate);
      debugPrint('🕐 Connection time: ${duration.inSeconds}s (connectedDate: ${newStatus.connectionInfo!.connectedDate})');
    }
  }

  /// Takes the tunnel down; a connect still being set up ends with [ConnectionCancelledException].
  Future<void> disconnect() async {
    final Completer<void>? cancel = _connectCancel;
    _connectCancel = null;
    if (cancel != null && !cancel.isCompleted) {
      cancel.completeError(ConnectionCancelledException('Disconnected during the connect'));
    }
    await _disconnectTunnel();
  }

  Future<void> _disconnectTunnel() async {
    try {
      _logger.logVpn('Starting VPN disconnection');

      _connectionStatus = ConnectionStatusFactory.disconnecting;
      notifyListeners();

      await _tunnel.disconnect();

      _connectionStatus = ConnectionStatusFactory.disconnected;
      notifyListeners();

      _logger.logVpn('VPN disconnection completed');
    } catch (e) {
      debugPrint('Error disconnecting VPN: $e');
      _logger.logVpn('Error disconnecting VPN: $e', level: 'ERROR');

      _connectionStatus = ConnectionStatusFactory.disconnected;
      notifyListeners();
    }
  }

  /// Forgets the config saved for the Quick Settings tile
  Future<void> clearLastConfig() async {
    try {
      await _tunnel.clearLastConfig();
      _logger.logVpn('Last VPN config cleared');
    } catch (e) {
      _logger.logVpn('Failed to clear last VPN config: $e', level: 'ERROR');
    }
  }

  Future<void> saveCurrentState() async {
    try {
      debugPrint('Saving VPN state before backgrounding');
      _logger.logVpn(
        'VPN state saved before backgrounding: $_connectionStatus',
      );
    } catch (e) {
      debugPrint('Failed to save VPN state: $e');
      _logger.logVpn('Failed to save VPN state: $e', level: 'ERROR');
    }
  }

  Future<void> restoreStateFromBackground() async {
    try {
      debugPrint('Restoring VPN state after backgrounding');
      final restoredStatus = await _statusManager.getCurrentStatus();
      _connectionStatus = restoredStatus;
      notifyListeners();
      _logger.logVpn('VPN state restored after backgrounding: ${restoredStatus.name}');

      // Log connection time if connected
      if (restoredStatus.isConnected && restoredStatus.connectionInfo != null) {
        final duration = DateTime.now().difference(restoredStatus.connectionInfo!.connectedDate);
        debugPrint('🕐 Connection time restored: ${duration.inSeconds}s (connectedDate: ${restoredStatus.connectionInfo!.connectedDate})');
      }
    } catch (e) {
      debugPrint('Failed to restore VPN state: $e');
      _logger.logVpn('Failed to restore VPN state: $e', level: 'ERROR');
    }
  }

  @override
  void dispose() {
    _statusManager.dispose();
    super.dispose();
  }

  /// Wait for VPN status to become connected.
  ///
  /// This method listens to the status stream and completes when
  /// the VPN reaches connected state at the OS level.
  Future<void> _waitForVpnConnectedStatus() async {
    final completer = Completer<void>();
    StreamSubscription? subscription;

    // Check current status first
    if (_statusManager.currentStatus.isConnected) {
      _logger.logVpn('VPN already connected');
      return;
    }

    // Listen for status changes
    subscription = _statusManager.statusStream.listen((status) {
      _logger.logVpn('Status stream update: ${status.name}');
      if (status.isConnected) {
        _logger.logVpn('VPN connected status detected');
        if (!completer.isCompleted) {
          completer.complete();
        }
        subscription?.cancel();
      }
    });

    try {
      await completer.future;
    } finally {
      subscription.cancel();
    }
  }

  /// Monitor app state and throw if app goes to background during connection.
  ///
  /// This prevents connections from hanging when the app is backgrounded
  /// during the connection process.
  Future<void> _monitorAppStateForBackground() async {
    final completer = Completer<void>();

    // On a desktop the window losing focus is not leaving the app: the attempt goes on
    // until it succeeds, fails or times out.
    if (!_tunnel.abandonsConnectingInBackground) {
      return completer.future;
    }

    // Listen to state app changes
    void listener() {
      if (_stateApp == StateApp.background) {
        _logger.logVpn('App went to background during connection');
        if (!completer.isCompleted) {
          completer.completeError(
            AppBackgroundException(
              'Connection cancelled due to app backgrounding',
            ),
          );
        }
      }
    }

    // Add listener
    addListener(listener);

    try {
      // This will complete with error if app is backgrounded
      // Otherwise it will wait indefinitely (which is fine, as the first
      // task or timeout will complete first)
      await completer.future;
    } finally {
      removeListener(listener);
    }
  }
}

class _VpnLifecycleObserver with WidgetsBindingObserver {
  final Function(AppLifecycleState) onStateChange;

  _VpnLifecycleObserver({required this.onStateChange});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    onStateChange(state);
  }
}
