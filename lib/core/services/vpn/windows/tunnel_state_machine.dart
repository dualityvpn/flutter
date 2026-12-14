import 'package:duality/core/services/vpn/tunnel/tunnel_status.dart';

/// What the tunnel does when the Xray process ends without being asked to.
enum CoreExitReaction {
  /// Start Xray again; the status stays "connecting" and keeps the time it came up.
  restart,

  /// Too many restarts in a short time: the tunnel is down.
  giveUp,

  /// The process was being stopped anyway.
  ignore,
}

/// The states of the Windows tunnel and the moves between them. It holds no process and runs
/// no command, so every move is checked by unit tests.
///
/// The time the tunnel came up is kept across restarts (a crash of Xray, a change of network):
/// the connection timer of the app does not start over when the tunnel recovers by itself.
final class TunnelStateMachine {
  /// At most this many restarts within [restartWindow]; one more is a failure.
  final int maxRestarts;
  final Duration restartWindow;

  TunnelStateMachine({this.maxRestarts = 3, this.restartWindow = const Duration(minutes: 1)});

  TunnelState _state = TunnelState.disconnected;
  DateTime? _connectedSince;
  final List<DateTime> _restarts = [];

  TunnelStatus get status => TunnelStatus(
    _state,
    connectedSince: _state == TunnelState.connected ? _connectedSince : null,
  );

  TunnelState get state => _state;

  /// A connect request. False when the tunnel is not down: the caller stops it first.
  bool begin() {
    if (_state != TunnelState.disconnected) return false;
    _state = TunnelState.connecting;
    _connectedSince = null;
    _restarts.clear();
    return true;
  }

  /// The adapter is up and configured.
  void up(DateTime now) {
    if (_state != TunnelState.connecting) {
      throw StateError('the tunnel came up while $_state');
    }
    _state = TunnelState.connected;
    _connectedSince ??= now;
  }

  /// Starting failed before the tunnel was up.
  void failed() {
    _state = TunnelState.disconnected;
    _connectedSince = null;
  }

  /// The Xray process ended on its own.
  CoreExitReaction coreExited(DateTime now) {
    if (_state == TunnelState.disconnecting || _state == TunnelState.disconnected) {
      return CoreExitReaction.ignore;
    }
    _restarts.removeWhere((time) => now.difference(time) > restartWindow);
    if (_restarts.length >= maxRestarts) {
      failed();
      return CoreExitReaction.giveUp;
    }
    _restarts.add(now);
    _state = TunnelState.connecting;
    return CoreExitReaction.restart;
  }

  /// The network the tunnel leaves through changed: Xray is started again on the new one.
  /// False when the tunnel is not up.
  bool networkChanged() {
    if (_state != TunnelState.connected) return false;
    _state = TunnelState.connecting;
    return true;
  }

  /// A disconnect request.
  void stopping() {
    _state = TunnelState.disconnecting;
  }

  /// The process is gone and the adapter with it.
  void stopped() {
    _state = TunnelState.disconnected;
    _connectedSince = null;
    _restarts.clear();
  }
}
