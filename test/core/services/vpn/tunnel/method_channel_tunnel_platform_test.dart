import 'package:duality/core/services/vpn/tunnel/method_channel_tunnel_platform.dart';
import 'package:duality/core/services/vpn/tunnel/tunnel_status.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Android tunnel keeps the calls `MainActivity.kt` answers: the same method names and
/// arguments as before the tunnel got its interface.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.duality.vpn/tunnel');
  final calls = <MethodCall>[];
  late Map<String, Object?> answers;

  setUp(() {
    calls.clear();
    answers = {'getStatus': 'connected', 'getConnectionStartTime': 1765195200000};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return answers[call.method];
    });
  });

  test('connect sends the configuration as the JSON of ConfigWithOutbound', () async {
    const config = ConfigWithOutbound(outboundSettings: {'config': '{"outbounds":[]}'}, configId: 'id-1');
    await MethodChannelTunnelPlatform().connect(config);
    expect(calls.single.method, 'connect');
    expect(calls.single.arguments, {'config': '{"outbound_settings":{"config":"{\\"outbounds\\":[]}"},"config_id":"id-1"}'});
  });

  test('disconnect and clearLastConfig', () async {
    final tunnel = MethodChannelTunnelPlatform();
    await tunnel.disconnect();
    await tunnel.clearLastConfig();
    expect(calls.map((call) => call.method), ['disconnect', 'clearLastConfig']);
  });

  test('the status is getStatus with getConnectionStartTime', () async {
    final status = await MethodChannelTunnelPlatform().currentStatus();
    expect(calls.map((call) => call.method), ['getStatus', 'getConnectionStartTime']);
    expect(status, TunnelStatus(TunnelState.connected, connectedSince: DateTime.fromMillisecondsSinceEpoch(1765195200000)));
  });

  test('connected without a start time has no start time; an unknown state is disconnected', () async {
    answers = {'getStatus': 'connected', 'getConnectionStartTime': 0};
    expect(await MethodChannelTunnelPlatform().currentStatus(), const TunnelStatus(TunnelState.connected));
    answers = {'getStatus': 'weird', 'getConnectionStartTime': null};
    expect(await MethodChannelTunnelPlatform().currentStatus(), TunnelStatus.disconnected);
  });

  test('onStatusChanged from the activity becomes a status change', () async {
    final tunnel = MethodChannelTunnelPlatform();
    final next = tunnel.statusChanges.first;
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      'com.duality.vpn/tunnel',
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('onStatusChanged', {'status': 'disconnecting', 'connectionStartTime': 0}),
      ),
      (_) {},
    );
    expect(await next, const TunnelStatus(TunnelState.disconnecting));
  });

  test('a phone abandons connecting in the background', () {
    expect(MethodChannelTunnelPlatform().abandonsConnectingInBackground, isTrue);
  });
}
