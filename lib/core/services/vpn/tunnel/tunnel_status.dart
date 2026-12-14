import 'package:equatable/equatable.dart';

enum TunnelState {
  disconnected,
  connecting,
  connected,
  disconnecting;

  /// The state named by a platform in its status reports; an unknown name is disconnected.
  static TunnelState fromName(String name) => switch (name.toLowerCase()) {
    'connected' => connected,
    'connecting' => connecting,
    'disconnecting' => disconnecting,
    _ => disconnected,
  };
}

/// The state of the tunnel as a platform reports it.
final class TunnelStatus extends Equatable {
  final TunnelState state;

  /// When the tunnel came up; null when the platform did not say.
  final DateTime? connectedSince;

  const TunnelStatus(this.state, {this.connectedSince});

  static const disconnected = TunnelStatus(TunnelState.disconnected);

  @override
  List<Object?> get props => [state, connectedSince];
}
