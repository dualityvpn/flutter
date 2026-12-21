import 'dart:convert';

import 'package:duality/features/service_plan/domain/entities/connection_status.dart';

/// The local Xray server of the test and the client configuration that points at it.
///
/// The client configuration has the shape of the one the backend issues (`/v4/vpn/config`,
/// `create_outbound_xray` and `create_xray_config_multi_region` of the backend): a Trojan
/// outbound over WebSocket and TLS with mux, `ip_address` next to the host name, a leastPing
/// balancer with an observatory, `direct_out` and `blackhole`, the torrent rule first. One
/// difference: the server has a self-signed certificate, which the client pins by its SHA-256
/// (`pinnedPeerCertSha256`) instead of trusting it; Xray-core 26 refuses `allowInsecure`.
final class TunnelTestConfigs {
  static const serverName = 'duality-test.invalid';
  static const wsPath = '/duality-test';

  final String serverAddress;
  final int serverPort;
  final String password;
  final String certificateSha256;

  const TunnelTestConfigs({
    required this.serverAddress,
    required this.serverPort,
    required this.password,
    required this.certificateSha256,
  });

  /// What the app's tunnel gets from the backend, wrapped the way the app wraps it.
  ConfigWithOutbound client() {
    const directPrefix = 'straight_test_';
    final response = {
      'data': {
        'config_id': '00000000-0000-4000-8000-000000000000',
        'outbounds': [
          {
            'protocol': 'trojan',
            'tag': '${directPrefix}a1',
            'mux': {'enabled': true, 'concurrency': 8, 'xudpConcurrency': 16, 'xudpProxyUDP443': 'allow'},
            'settings': {
              'servers': [
                {
                  'address': serverName,
                  'port': serverPort,
                  'password': password,
                  'email': 'tunnel-test',
                  'ip_address': serverAddress,
                },
              ],
            },
            'streamSettings': {
              'network': 'ws',
              'security': 'tls',
              'wsSettings': {
                'path': wsPath,
                'host': serverName,
                'headers': {'Host': serverName, 'User-Agent': 'Mozilla/5.0'},
              },
              'tlsSettings': {
                'serverName': serverName,
                'allowInsecure': false,
                'pinnedPeerCertSha256': certificateSha256,
                'alpn': ['http/1.1'],
                'maxVersion': '1.3',
                'minVersion': '1.2',
                'enableSessionResumption': true,
                'rejectUnknownSni': false,
              },
            },
            'proxySettings': null,
          },
          {'protocol': 'freedom', 'tag': 'direct_out', 'settings': {}},
          {'protocol': 'blackhole', 'tag': 'blackhole', 'settings': {}},
        ],
        'observatory': {
          'subjectSelector': [directPrefix],
          'probeURL': 'https://www.google.com/generate_204',
          'probeInterval': '2m',
          'enableConcurrency': true,
        },
        'routing': {
          'domainMatcher': 'hybrid',
          'domainStrategy': 'IPOnDemand',
          'balancers': [
            {
              'tag': 'main_balancer',
              'selector': [directPrefix],
              'strategy': {'type': 'leastPing'},
              'fallbackTag': 'blackhole',
            },
          ],
          'rules': [
            {'protocol': ['bittorrent'], 'outboundTag': 'blackhole'},
            {'balancerTag': 'main_balancer', 'network': 'tcp,udp'},
          ],
        },
      },
      'meta': null,
    };
    return ConfigWithOutbound(
      outboundSettings: {'config': jsonEncode(response['data'])},
      configId: '00000000-0000-4000-8000-000000000000',
    );
  }

  /// The server: the Trojan inbound of a node (dualityvpn/node, terraform/cloud-init.yml), with TLS
  /// in Xray itself instead of the node's nginx in front, and the access log on. Its own
  /// connections leave through [physicalInterface], not through the tunnel of the client
  /// running on the same computer.
  static Map<String, dynamic> server({
    required int port,
    required String password,
    required String certificateFile,
    required String keyFile,
    required String accessLog,
    required String physicalInterface,
  }) => {
    'log': {'loglevel': 'info', 'access': accessLog},
    'inbounds': [
      {
        'listen': '0.0.0.0',
        'port': port,
        'protocol': 'trojan',
        'tag': 'inbound',
        'settings': {
          'clients': [
            {'password': password, 'email': 'tunnel-test'},
          ],
        },
        'streamSettings': {
          'network': 'ws',
          'security': 'tls',
          'wsSettings': {'path': wsPath},
          'tlsSettings': {
            'certificates': [
              {'certificateFile': certificateFile, 'keyFile': keyFile},
            ],
          },
        },
      },
    ],
    'outbounds': [
      {
        'tag': 'direct',
        'protocol': 'freedom',
        'streamSettings': {
          'sockopt': {'interface': physicalInterface},
        },
      },
    ],
  };
}
