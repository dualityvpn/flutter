import 'dart:async';
import 'dart:convert';

import 'package:duality/core/services/vpn/tunnel/tunnel_platform.dart';
import 'package:duality/core/services/vpn/tunnel/tunnel_status.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';
import 'package:flutter/services.dart';

/// The tunnel of the Android app: `DualityVpnService.kt`, reached through the method channel
/// of `MainActivity.kt`.
final class MethodChannelTunnelPlatform implements TunnelPlatform {
  static const MethodChannel _channel = MethodChannel('com.duality.vpn/tunnel');

  final StreamController<TunnelStatus> _statusChanges = StreamController<TunnelStatus>.broadcast();

  MethodChannelTunnelPlatform() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onStatusChanged') {
        final String status = call.arguments['status'] ?? 'disconnected';
        final int? connectionStartTimeMs = call.arguments['connectionStartTime'];
        _statusChanges.add(_status(status, connectionStartTimeMs));
      }
    });
  }

  @override
  Future<void> connect(ConfigWithOutbound config) async {
    await _channel.invokeMethod('connect', {
      'config': jsonEncode(config.toJson()),
    });
  }

  @override
  Future<void> disconnect() async {
    await _channel.invokeMethod('disconnect');
  }

  @override
  Future<TunnelStatus> currentStatus() async {
    final status = await _channel.invokeMethod<String>('getStatus');
    final int? connectionStartTimeMs = await _channel.invokeMethod<int>('getConnectionStartTime');
    return _status(status ?? 'disconnected', connectionStartTimeMs);
  }

  @override
  Stream<TunnelStatus> get statusChanges => _statusChanges.stream;

  @override
  Future<void> clearLastConfig() async {
    await _channel.invokeMethod('clearLastConfig');
  }

  @override
  bool get abandonsConnectingInBackground => true;

  /// The service clears the start time when it stops, so a time of 0 comes with a state
  /// that is no longer connected.
  static TunnelStatus _status(String name, int? connectionStartTimeMs) => TunnelStatus(
    TunnelState.fromName(name),
    connectedSince: connectionStartTimeMs != null && connectionStartTimeMs > 0
        ? DateTime.fromMillisecondsSinceEpoch(connectionStartTimeMs)
        : null,
  );
}
