import 'dart:async';

import 'package:duality/core/enums/vpn_connection_type.dart';
import 'package:duality/core/services/vpn/vpn_interactor.dart';
import 'package:injectable/injectable.dart';

import 'package:duality/core/services/vpn/vpn_service.dart';

@LazySingleton(as: VpnService)
class VpnServiceImpl implements VpnService {
  final VPNInteractor _vpnInteractor;

  VpnServiceImpl(this._vpnInteractor);

  @override
  Future<void> connect(String config) async {
    // This is a simplified bridge implementation
    // In a real implementation, you'd parse the config string appropriately
    throw UnimplementedError('Connect functionality moved to VPNInteractor');
  }

  @override
  Future<void> disconnect() async {
    return _vpnInteractor.disconnect();
  }

  @override
  Stream<VpnConnectionType>? get vpnStream {
    // Convert VPNInteractor's stream to VpnConnectionType stream
    // This is a simplified implementation
    return const Stream.empty();
  }

  @override
  VpnConnectionType get vpnConnectionType {
    // Map VPNInteractor connection status to VpnConnectionType
    switch (_vpnInteractor.connectionStatus.runtimeType.toString()) {
      case 'ConnectionStatusConnected':
        return VpnConnectionType.connected;
      case 'ConnectionStatusConnecting':
        return VpnConnectionType.connecting;
      case 'ConnectionStatusDisconnecting':
        return VpnConnectionType.disconnecting;
      case 'ConnectionStatusDisconnected':
      default:
        return VpnConnectionType.disconnected;
    }
  }

  @override
  void dispose() {
    // VPNInteractor manages its own lifecycle
  }
}
