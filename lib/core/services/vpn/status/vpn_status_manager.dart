import 'dart:async';
import 'package:duality/core/services/vpn/tunnel/tunnel_platform.dart';
import 'package:duality/core/services/vpn/tunnel/tunnel_status.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';
import 'package:duality/core/services/vpn/vpn_logger.dart';

/// Simple VPN Status Manager - follows Xstream approach
class VPNStatusManager {
  final TunnelPlatform _tunnel;

  final StreamController<ConnectionStatus> _statusController = StreamController<ConnectionStatus>.broadcast();
  final VpnLogger _logger;

  ConnectionStatus _currentStatus = ConnectionStatusFactory.disconnected;
  bool _isListening = false;
  DateTime? _connectionStartTime;

  VPNStatusManager(this._tunnel, {VpnLogger? logger}) : _logger = logger ?? VpnLogger() {
    _setupStatusListener();
  }

  Stream<ConnectionStatus> get statusStream => _statusController.stream;
  ConnectionStatus get currentStatus => _currentStatus;

  void _setupStatusListener() {
    _tunnel.statusChanges.listen((tunnelStatus) {
      if (_isListening) {
        final newStatus = _mapToConnectionStatus(tunnelStatus);

        if (newStatus != _currentStatus) {
          _currentStatus = newStatus;
          _statusController.add(newStatus);
          _logger.logVpn('Status changed: ${newStatus.name}');
        }
      }
    });
  }

  Future<ConnectionStatus> getCurrentStatus() async {
    try {
      final tunnelStatus = await _tunnel.currentStatus();
      _logger.logVpn(
        'Native VPN status response: ${tunnelStatus.state.name}, '
        'connected since: ${tunnelStatus.connectedSince}',
      );

      final newStatus = _mapToConnectionStatus(tunnelStatus);

      if (newStatus != _currentStatus) {
        _logger.logVpn(
          'Status changed: ${_currentStatus.name} -> ${newStatus.name}',
        );
        _currentStatus = newStatus;
        _statusController.add(newStatus);
      }

      return newStatus;
    } catch (e) {
      _logger.logVpn('Failed to get status: $e', level: 'ERROR');
      // If we can't get status, assume disconnected for safety
      const disconnectedStatus = ConnectionStatusFactory.disconnected;
      if (_currentStatus != disconnectedStatus) {
        _currentStatus = disconnectedStatus;
        _statusController.add(disconnectedStatus);
      }
      return disconnectedStatus;
    }
  }

  void startListening() {
    _isListening = true;
    getCurrentStatus(); // Get initial status
  }

  void stopListening() {
    _isListening = false;
  }

  /// Force reset connection start time for new connection
  void resetConnectionTime() {
    _connectionStartTime = DateTime.now();
    _logger.logVpn('Connection time reset to: $_connectionStartTime');
  }

  ConnectionStatus _mapToConnectionStatus(TunnelStatus tunnelStatus) {
    switch (tunnelStatus.state) {
      case TunnelState.connected:
        // ALWAYS use connection start time from native (single source of truth)
        // Native clears this on disconnect, so if it's 0 or null, we're not really connected
        final connectedDate = tunnelStatus.connectedSince;
        if (connectedDate != null) {
          _connectionStartTime = connectedDate;
          _logger.logVpn('VPN connected - time from native: $connectedDate');
          return ConnectionStatusFactory.connected(
            VpnConnectionInfo(connectedDate: connectedDate),
          );
        } else {
          // Native has no connection time, treat as disconnected
          _logger.logVpn('VPN status is connected but no connection time from native - treating as disconnected');
          _connectionStartTime = null;
          return ConnectionStatusFactory.disconnected;
        }
      case TunnelState.connecting:
        return ConnectionStatusFactory.connecting;
      case TunnelState.disconnecting:
        return ConnectionStatusFactory.disconnecting;
      case TunnelState.disconnected:
        // Clear connection start time when disconnected
        _connectionStartTime = null;
        _logger.logVpn('VPN disconnected - cleared connection start time');
        return ConnectionStatusFactory.disconnected;
    }
  }

  void dispose() {
    stopListening();
    _statusController.close();
  }
}
