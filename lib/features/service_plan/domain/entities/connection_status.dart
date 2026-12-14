import 'package:equatable/equatable.dart';

// VPN Configuration Models
class ConfigWithOutbound extends Equatable {
  final Map<String, dynamic> outboundSettings;
  final String? configId;

  const ConfigWithOutbound({
    required this.outboundSettings,
    this.configId,
  });

  Map<String, dynamic> toJson() => {
    'outbound_settings': outboundSettings,
    if (configId != null) 'config_id': configId,
  };

  factory ConfigWithOutbound.fromJson(Map<String, dynamic> json) => ConfigWithOutbound(
    outboundSettings: json['outbound_settings'] as Map<String, dynamic>,
    configId: json['config_id'] as String?,
  );

  @override
  List<Object?> get props => [outboundSettings, configId];
}

class VpnConnectionInfo extends Equatable {
  final DateTime connectedDate;

  const VpnConnectionInfo({required this.connectedDate});

  @override
  List<Object?> get props => [connectedDate];
}

sealed class ConnectionStatus extends Equatable {
  const ConnectionStatus();
}

class ConnectionStatusDisconnected extends ConnectionStatus {
  const ConnectionStatusDisconnected();

  @override
  List<Object?> get props => [];
}

class ConnectionStatusConnecting extends ConnectionStatus {
  const ConnectionStatusConnecting();

  @override
  List<Object?> get props => [];
}

class ConnectionStatusConnected extends ConnectionStatus {
  final VpnConnectionInfo info;

  const ConnectionStatusConnected(this.info);

  @override
  List<Object?> get props => [info];
}

class ConnectionStatusDisconnecting extends ConnectionStatus {
  const ConnectionStatusDisconnecting();

  @override
  List<Object?> get props => [];
}

// Static factory methods for easy access
extension ConnectionStatusFactory on ConnectionStatus {
  static const ConnectionStatus disconnected = ConnectionStatusDisconnected();
  static const ConnectionStatus connecting = ConnectionStatusConnecting();
  static const ConnectionStatus disconnecting = ConnectionStatusDisconnecting();

  static ConnectionStatus connected(VpnConnectionInfo info) => ConnectionStatusConnected(info);

  bool get isConnected => this is ConnectionStatusConnected;

  VpnConnectionInfo? get connectionInfo => switch (this) {
    ConnectionStatusConnected(info: final info) => info,
    _ => null,
  };

  String get name => switch (this) {
    ConnectionStatusDisconnected() => 'disconnected',
    ConnectionStatusConnecting() => 'connecting',
    ConnectionStatusConnected() => 'connected',
    ConnectionStatusDisconnecting() => 'disconnecting',
  };
}
