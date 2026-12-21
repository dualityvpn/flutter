import 'dart:async';

import 'package:duality/core/exceptions/vpn_exceptions.dart';
import 'package:duality/core/services/vpn/tunnel/tunnel_platform.dart';
import 'package:duality/core/services/vpn/tunnel/tunnel_status.dart';
import 'package:duality/core/services/vpn/vpn_interactor.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';
import 'package:flutter_test/flutter_test.dart';

/// A tunnel that accepts the connect and never comes up, as one does while it is being set up.
class _PendingTunnel implements TunnelPlatform {
  final StreamController<TunnelStatus> _statusChanges = StreamController.broadcast();
  int disconnects = 0;

  @override
  Future<void> connect(ConfigWithOutbound config) async {}

  @override
  Future<void> disconnect() async => disconnects++;

  @override
  Future<TunnelStatus> currentStatus() async => TunnelStatus.disconnected;

  @override
  Stream<TunnelStatus> get statusChanges => _statusChanges.stream;

  @override
  Future<void> clearLastConfig() async {}

  @override
  bool get abandonsConnectingInBackground => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a disconnect during the connect ends it with ConnectionCancelledException at once', () async {
    final tunnel = _PendingTunnel();
    final interactor = VPNInteractor(tunnel);

    final cancelled = expectLater(
      interactor.connect(const ConfigWithOutbound(outboundSettings: {})).timeout(const Duration(seconds: 5)),
      throwsA(isA<ConnectionCancelledException>()),
    );
    await Future<void>.delayed(Duration.zero);
    await interactor.disconnect();

    await cancelled;
    // The user's disconnect took the tunnel down; the cancelled connect does not do it again
    expect(tunnel.disconnects, 1);
  });

  test('a disconnect after the connect has ended cancels nothing', () async {
    final tunnel = _PendingTunnel();
    final interactor = VPNInteractor(tunnel);

    await interactor.disconnect();

    expect(tunnel.disconnects, 1);
  });
}
