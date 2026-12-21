import 'dart:convert';

import 'package:duality/core/services/vpn/windows/windows_xray_config.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';
import 'package:flutter_test/flutter_test.dart';

/// A configuration in the shape the backend issues (`/v4/vpn/config`): a direct Trojan
/// outbound with `ip_address`, one without it, one carried through a bridge, `direct_out`
/// and `blackhole`.
Map<String, dynamic> _backendConfig() => {
  'config_id': 'c0ffee',
  'outbounds': [
    {
      'protocol': 'trojan',
      'tag': 'straight_de_a',
      'mux': {'enabled': true, 'concurrency': 8},
      'settings': {
        'servers': [
          {'address': 'de1.example.net', 'port': 443, 'password': 'p', 'email': 'u', 'ip_address': '203.0.113.10'},
        ],
      },
      'streamSettings': {
        'network': 'ws',
        'security': 'tls',
        'wsSettings': {'path': '/p', 'host': 'de1.example.net', 'headers': {'Host': 'de1.example.net'}},
        'tlsSettings': {'serverName': 'de1.example.net', 'allowInsecure': false},
      },
      'proxySettings': null,
    },
    {
      'protocol': 'trojan',
      'tag': 'straight_de_b',
      'settings': {
        'servers': [
          {'address': 'de2.example.net', 'port': 443, 'password': 'p'},
        ],
      },
      'streamSettings': {'network': 'ws', 'security': 'tls', 'wsSettings': {'path': '/p'}},
    },
    {
      'protocol': 'trojan',
      'tag': 'proxy_de_c',
      'settings': {
        'servers': [
          {'address': 'de3.example.net', 'port': 443, 'password': 'p'},
        ],
      },
      'proxySettings': {'tag': 'bridge_ru_x', 'transportLayer': true},
    },
    {'protocol': 'freedom', 'tag': 'direct_out', 'settings': {}},
    {'protocol': 'blackhole', 'tag': 'blackhole', 'settings': {}},
  ],
  'routing': {'rules': <Object>[]},
};

ConfigWithOutbound _wrapped(Map<String, dynamic> data, {bool withDataWrapper = true}) => ConfigWithOutbound(
  outboundSettings: {'config': jsonEncode(withDataWrapper ? {'data': data, 'meta': null} : data)},
  configId: 'c0ffee',
);

Map<String, dynamic> _outbound(Map<String, dynamic> config, String tag) =>
    (config['outbounds'] as List).cast<Map<String, dynamic>>().firstWhere((outbound) => outbound['tag'] == tag);

void main() {
  final rendered = WindowsXrayConfig.fromConnection(_wrapped(_backendConfig())).render(
    physicalInterface: 'Wi-Fi',
    lookedUp: {'de2.example.net': '198.51.100.20'},
  );

  test('reads the configuration with and without the data wrapper, and as the bare settings', () {
    for (final config in [
      _wrapped(_backendConfig()),
      _wrapped(_backendConfig(), withDataWrapper: false),
      ConfigWithOutbound(outboundSettings: _backendConfig()),
    ]) {
      expect(WindowsXrayConfig.fromConnection(config).serverEndpoints.length, 2);
    }
  });

  test('refuses what Xray cannot run', () {
    expect(() => WindowsXrayConfig.fromConnection(const ConfigWithOutbound(outboundSettings: {'config': '{not json'})),
        throwsA(isA<InvalidTunnelConfigException>()));
    expect(() => WindowsXrayConfig.fromConnection(const ConfigWithOutbound(outboundSettings: {'config': '{"outbounds":[]}'})),
        throwsA(isA<InvalidTunnelConfigException>()));
  });

  test('only host names without ip_address are looked up, and not those behind a bridge', () {
    expect(WindowsXrayConfig.fromConnection(_wrapped(_backendConfig())).hostNamesToLookUp, {'de2.example.net'});
  });

  test('the tun inbound is the Wintun adapter of the tunnel, with sniffing off', () {
    final inbound = (rendered['inbounds'] as List).single as Map<String, dynamic>;
    expect(inbound['protocol'], 'tun');
    expect(inbound['settings'], {'name': 'DualityTunnel', 'MTU': 1500});
    expect(inbound['sniffing'], {'enabled': false});
  });

  test('the server is dialled by the published ip_address; TLS and WebSocket keep the host name', () {
    final outbound = _outbound(rendered, 'straight_de_a');
    final server = (outbound['settings']['servers'] as List).single as Map<String, dynamic>;
    expect(server['address'], '203.0.113.10');
    expect(outbound['streamSettings']['tlsSettings']['serverName'], 'de1.example.net');
    expect(outbound['streamSettings']['wsSettings']['headers'], {'Host': 'de1.example.net'});
    expect(outbound['mux'], {'enabled': true, 'concurrency': 8}, reason: 'the rest passes through');
  });

  test('without ip_address the looked-up address is dialled and the host name added for TLS and WebSocket', () {
    final outbound = _outbound(rendered, 'straight_de_b');
    expect(outbound['settings']['servers'][0]['address'], '198.51.100.20');
    expect(outbound['streamSettings']['tlsSettings'], {'serverName': 'de2.example.net'});
    expect(outbound['streamSettings']['wsSettings'], {'path': '/p', 'host': 'de2.example.net'});
  });

  test("the outbounds that dial out leave through the physical adapter; Xray's own traffic never loops into the tunnel", () {
    for (final tag in ['straight_de_a', 'straight_de_b', 'direct_out']) {
      expect(_outbound(rendered, tag)['streamSettings']['sockopt'], {'interface': 'Wi-Fi'}, reason: tag);
    }
  });

  test('an outbound carried through a bridge and blackhole are left as they are', () {
    final bridged = _outbound(rendered, 'proxy_de_c');
    expect(bridged.containsKey('streamSettings'), isFalse);
    expect(bridged['settings']['servers'][0]['address'], 'de3.example.net');
    expect(_outbound(rendered, 'blackhole'), {'protocol': 'blackhole', 'tag': 'blackhole', 'settings': {}});
  });

  test('null values are removed (Xray-core expects the field to be absent)', () {
    expect(_outbound(rendered, 'straight_de_a').containsKey('proxySettings'), isFalse);
    expect(jsonEncode(rendered), isNot(contains('null')));
  });

  test('a tun inbound of the backend is replaced, other inbounds stay', () {
    final data = _backendConfig()
      ..['inbounds'] = [
        {'protocol': 'tun', 'settings': {'name': 'other'}},
        {'protocol': 'socks', 'listen': '127.0.0.1', 'port': 10808},
      ];
    final config = WindowsXrayConfig.fromConnection(_wrapped(data)).render(physicalInterface: 'Ethernet', lookedUp: const {});
    expect((config['inbounds'] as List).map((inbound) => inbound['protocol']), ['tun', 'socks']);
  });

  test('the backend configuration itself is not changed by rendering', () {
    final source = WindowsXrayConfig.fromConnection(_wrapped(_backendConfig()));
    source.render(physicalInterface: 'Ethernet', lookedUp: const {});
    expect(source.serverEndpoints.first.address, 'de1.example.net');
  });
}
