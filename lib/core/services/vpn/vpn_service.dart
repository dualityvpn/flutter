import 'dart:async';

import 'package:duality/core/enums/vpn_connection_type.dart';

abstract interface class VpnService {
  Future<void> connect(String config);

  Future<void> disconnect();

  Stream<VpnConnectionType>? get vpnStream;

  VpnConnectionType get vpnConnectionType;

  void dispose();
}
