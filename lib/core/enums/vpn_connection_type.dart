import 'package:duality/generated/l10n.dart';
import 'package:flutter/material.dart';

enum VpnConnectionType {
  disconnected,
  connected,
  connecting,
  disconnecting;

  String buttonText(BuildContext context) {
    switch (this) {
      case VpnConnectionType.disconnected:
        return S.of(context).dashboardButtonTitleConnect;
      case VpnConnectionType.connected:
        return S.of(context).dashboardButtonTitleDisconnect;
      case VpnConnectionType.connecting:
        return S.of(context).dashboardButtonTitleConnecting;
      case VpnConnectionType.disconnecting:
        return S.of(context).dashboardButtonTitleDisconnecting;
    }
  }

  String status(BuildContext context) {
    switch (this) {
      case VpnConnectionType.disconnected:
        return S.of(context).commonDisconnected;
      case VpnConnectionType.connected:
        return S.of(context).commonConnected;
      case VpnConnectionType.connecting:
        return S.of(context).dashboardButtonTitleConnecting;
      case VpnConnectionType.disconnecting:
        return S.of(context).dashboardButtonTitleDisconnecting;
    }
  }

  static VpnConnectionType vpnConnectionType(String type) {
    if (type == "disconnecting") {
      return VpnConnectionType.disconnecting;
    } else if (type == "connected") {
      return VpnConnectionType.connected;
    } else if (type == "connecting") {
      return VpnConnectionType.connecting;
    } else {
      return VpnConnectionType.disconnected;
    }
  }

  bool get isDisconnected => this == VpnConnectionType.disconnected;
}
