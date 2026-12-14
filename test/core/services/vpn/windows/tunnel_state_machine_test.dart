import 'package:duality/core/services/vpn/tunnel/tunnel_status.dart';
import 'package:duality/core/services/vpn/windows/tunnel_state_machine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t0 = DateTime(2026, 12, 8, 12);

  test('connect, up, disconnect', () {
    final machine = TunnelStateMachine();
    expect(machine.status, TunnelStatus.disconnected);
    expect(machine.begin(), isTrue);
    expect(machine.status.state, TunnelState.connecting);
    machine.up(t0);
    expect(machine.status, TunnelStatus(TunnelState.connected, connectedSince: t0));
    machine.stopping();
    expect(machine.status.state, TunnelState.disconnecting);
    machine.stopped();
    expect(machine.status, TunnelStatus.disconnected);
  });

  test('a second connect while not down is refused', () {
    final machine = TunnelStateMachine()..begin();
    expect(machine.begin(), isFalse);
    machine.up(t0);
    expect(machine.begin(), isFalse);
  });

  test('up is only accepted while connecting', () {
    expect(() => TunnelStateMachine().up(t0), throwsStateError);
  });

  test('a crash of Xray restarts the tunnel and keeps the time it came up', () {
    final machine = TunnelStateMachine()..begin();
    machine.up(t0);
    expect(machine.coreExited(t0.add(const Duration(minutes: 5))), CoreExitReaction.restart);
    expect(machine.status.state, TunnelState.connecting);
    expect(machine.status.connectedSince, isNull, reason: 'not connected while restarting');
    machine.up(t0.add(const Duration(minutes: 5, seconds: 2)));
    expect(machine.status.connectedSince, t0, reason: 'the timer does not start over');
  });

  test('too many crashes in a minute give up', () {
    final machine = TunnelStateMachine(maxRestarts: 3)..begin();
    machine.up(t0);
    for (var i = 0; i < 3; i++) {
      expect(machine.coreExited(t0.add(Duration(seconds: i * 10))), CoreExitReaction.restart);
      machine.up(t0.add(Duration(seconds: i * 10 + 1)));
    }
    expect(machine.coreExited(t0.add(const Duration(seconds: 35))), CoreExitReaction.giveUp);
    expect(machine.status, TunnelStatus.disconnected);
  });

  test('crashes spread out over time keep being restarted', () {
    final machine = TunnelStateMachine(maxRestarts: 3)..begin();
    machine.up(t0);
    for (var i = 0; i < 10; i++) {
      expect(machine.coreExited(t0.add(Duration(minutes: i * 2))), CoreExitReaction.restart);
      machine.up(t0.add(Duration(minutes: i * 2, seconds: 1)));
    }
  });

  test('an exit while stopping or stopped is expected', () {
    final machine = TunnelStateMachine()..begin();
    machine.up(t0);
    machine.stopping();
    expect(machine.coreExited(t0), CoreExitReaction.ignore);
    machine.stopped();
    expect(machine.coreExited(t0), CoreExitReaction.ignore);
  });

  test('a network change restarts only a tunnel that is up', () {
    final machine = TunnelStateMachine();
    expect(machine.networkChanged(), isFalse);
    machine.begin();
    expect(machine.networkChanged(), isFalse);
    machine.up(t0);
    expect(machine.networkChanged(), isTrue);
    expect(machine.status.state, TunnelState.connecting);
    machine.up(t0.add(const Duration(seconds: 3)));
    expect(machine.status.connectedSince, t0);
  });

  test('a new connect after a disconnect starts a new timer', () {
    final machine = TunnelStateMachine()..begin();
    machine.up(t0);
    machine
      ..stopping()
      ..stopped()
      ..begin();
    machine.up(t0.add(const Duration(hours: 1)));
    expect(machine.status.connectedSince, t0.add(const Duration(hours: 1)));
  });
}
