import 'dart:convert';
import 'dart:io';

import 'package:duality/core/services/vpn/windows/windows_tunnel_adapter.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';

/// The configuration from the backend is not an Xray configuration the tunnel can run.
final class InvalidTunnelConfigException implements Exception {
  final String message;

  const InvalidTunnelConfigException(this.message);

  @override
  String toString() => 'InvalidTunnelConfigException: $message';
}

/// One server an outbound dials: the `servers` entries of Trojan and Shadowsocks, the `vnext`
/// entries of VLESS and VMess.
final class XrayServerEndpoint {
  /// The host name or address the outbound dials.
  final String address;

  /// The server's IPv4 address that the backend publishes next to the host name
  /// (`ip_address`), so the client can dial it without DNS. Absent for outbounds carried
  /// through a bridge and in older configurations.
  final String? ipAddress;

  const XrayServerEndpoint({required this.address, this.ipAddress});

  bool get isHostName => InternetAddress.tryParse(address) == null;

  /// Whether the address has to be looked up before the tunnel is up.
  bool get needsLookup => isHostName && ipAddress == null;

  factory XrayServerEndpoint.fromJson(Map<String, dynamic> json) {
    final address = json['address'];
    final ipAddress = json['ip_address'];
    if (address is! String) {
      throw const InvalidTunnelConfigException('a server entry has no address');
    }
    return XrayServerEndpoint(address: address, ipAddress: ipAddress is String ? ipAddress : null);
  }
}

/// The Xray configuration from the backend, made runnable by Xray-core on Windows.
///
/// The configuration is passed through as on Android (`XrayConfigBuilder.kt`); the tunnel
/// adds only what Windows needs:
/// - a `tun` inbound, the Wintun adapter [WindowsTunnelAdapter.name], in place of the SOCKS
///   inbound that tun2socks uses on Android;
/// - on every outbound that dials out itself, `sockopt.interface` set to the network adapter
///   that holds the default route, so Xray's own connections leave through that adapter
///   instead of looping back into the tunnel (Android does this with `VpnService.protect`);
/// - the server addresses as IP addresses: the published `ip_address`, or the address looked
///   up before the tunnel came up. A host name would have to be resolved through the tunnel,
///   which needs the server it names. The host name stays the TLS server name and the
///   WebSocket host.
final class WindowsXrayConfig {
  final Map<String, dynamic> _document;

  WindowsXrayConfig._(this._document);

  /// Reads the configuration the way `MainActivity.kt` does: `outbound_settings.config` is
  /// the JSON of the backend's response, with or without its `data` wrapper.
  factory WindowsXrayConfig.fromConnection(ConfigWithOutbound config) {
    final settings = config.outboundSettings;
    final Object? source = settings.containsKey('config') ? settings['config'] : settings;
    final Object? decoded = source is String ? _decode(source) : source;
    if (decoded is! Map<String, dynamic>) {
      throw const InvalidTunnelConfigException('the configuration is not a JSON object');
    }
    final Object? data = decoded['data'];
    final document = data is Map<String, dynamic> ? data : decoded;
    final outbounds = document['outbounds'];
    if (outbounds is! List || outbounds.isEmpty) {
      throw const InvalidTunnelConfigException('the configuration has no outbounds');
    }
    return WindowsXrayConfig._(document);
  }

  static Object? _decode(String json) {
    try {
      return jsonDecode(json);
    } on FormatException catch (e) {
      throw InvalidTunnelConfigException('the configuration is not JSON: ${e.message}');
    }
  }

  /// The servers of the outbounds that dial out themselves.
  List<XrayServerEndpoint> get serverEndpoints => [
    for (final outbound in _directOutbounds(_document))
      for (final entry in _serverEntries(outbound)) XrayServerEndpoint.fromJson(entry),
  ];

  /// The host names to look up before the tunnel comes up.
  Set<String> get hostNamesToLookUp => {
    for (final endpoint in serverEndpoints)
      if (endpoint.needsLookup) endpoint.address,
  };

  /// The configuration for xray.exe. [physicalInterface] is the name of the adapter with the
  /// default route; [lookedUp] maps each of [hostNamesToLookUp] to its IPv4 address.
  Map<String, dynamic> render({
    required String physicalInterface,
    required Map<String, String> lookedUp,
  }) {
    final document = _withoutNulls(jsonDecode(jsonEncode(_document))) as Map<String, dynamic>;

    final inbounds = [
      for (final inbound in (document['inbounds'] as List? ?? const []))
        if (inbound is Map<String, dynamic> && inbound['protocol'] != 'tun') inbound,
    ];
    document['inbounds'] = [_tunInbound, ...inbounds];

    for (final outbound in _directOutbounds(document)) {
      if (outbound['protocol'] == 'blackhole') continue;
      final streamSettings = _object(outbound, 'streamSettings');
      _object(streamSettings, 'sockopt')['interface'] = physicalInterface;
      for (final entry in _serverEntries(outbound)) {
        final endpoint = XrayServerEndpoint.fromJson(entry);
        final ip = endpoint.ipAddress ?? lookedUp[endpoint.address];
        if (!endpoint.isHostName || ip == null) continue;
        entry['address'] = ip;
        _keepHostName(streamSettings, endpoint.address);
      }
    }

    document.putIfAbsent('log', () => {'loglevel': 'warning'});
    return document;
  }

  static const _tunInbound = {
    'tag': 'tun-in',
    'protocol': 'tun',
    'port': 0,
    'settings': {'name': WindowsTunnelAdapter.name, 'MTU': 1500},
    // Off as on Android: the QUIC sniffer of Xray-core panics (XTLS/Xray-core#4396).
    'sniffing': {'enabled': false},
  };

  /// Outbounds without `proxySettings`: an outbound carried through another one (a bridge)
  /// does not dial out itself.
  static Iterable<Map<String, dynamic>> _directOutbounds(Map<String, dynamic> document) =>
      (document['outbounds'] as List).whereType<Map<String, dynamic>>().where(
        (outbound) => outbound['proxySettings'] == null,
      );

  static Iterable<Map<String, dynamic>> _serverEntries(Map<String, dynamic> outbound) {
    final settings = outbound['settings'];
    if (settings is! Map<String, dynamic>) return const [];
    return [
      for (final key in const ['servers', 'vnext'])
        if (settings[key] case final List entries) ...entries.whereType<Map<String, dynamic>>(),
    ];
  }

  /// The host name the server answers to stays in TLS (server name) and in the WebSocket
  /// request (Host) when the address becomes an IP address.
  static void _keepHostName(Map<String, dynamic> streamSettings, String hostName) {
    if (streamSettings['security'] == 'tls') {
      _object(streamSettings, 'tlsSettings').putIfAbsent('serverName', () => hostName);
    }
    if (streamSettings['network'] == 'ws') {
      final ws = _object(streamSettings, 'wsSettings');
      final headers = ws['headers'];
      final hasHostHeader = headers is Map && headers.containsKey('Host');
      if (!hasHostHeader) ws.putIfAbsent('host', () => hostName);
    }
  }

  static Map<String, dynamic> _object(Map<String, dynamic> parent, String key) {
    final value = parent[key];
    if (value is Map<String, dynamic>) return value;
    final created = <String, dynamic>{};
    parent[key] = created;
    return created;
  }

  /// Xray-core expects an absent field rather than null (the same as `removeNullValues` of
  /// `XrayConfigBuilder.kt`).
  static Object? _withoutNulls(Object? value) => switch (value) {
    final Map<String, dynamic> map => {
      for (final entry in map.entries)
        if (entry.value != null) entry.key: _withoutNulls(entry.value),
    },
    final List<dynamic> list => [for (final item in list) _withoutNulls(item)],
    _ => value,
  };
}
