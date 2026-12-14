import 'dart:io';

import 'package:duality/core/services/vpn/windows/windows_network_parsers.dart';

/// What the tunnel asks the operating system about the network, apart from the commands of
/// `WindowsTunnelAdapter`: the interfaces with their addresses, and the address of a host.
abstract interface class NetworkLookup {
  Future<List<NamedInterface>> interfaces();

  /// The IPv4 address of [hostName], from the DNS servers of the computer.
  Future<String> ipv4Of(String hostName);

  /// Whether a socket can be bound to [address] of this computer: false while Windows has
  /// not finished setting the address up.
  Future<bool> canBind(String address);
}

final class IoNetworkLookup implements NetworkLookup {
  const IoNetworkLookup();

  @override
  Future<List<NamedInterface>> interfaces() async => [
    for (final interface in await NetworkInterface.list(type: InternetAddressType.IPv4))
      NamedInterface(interface.name, [for (final address in interface.addresses) address.address]),
  ];

  @override
  Future<String> ipv4Of(String hostName) async {
    final addresses = await InternetAddress.lookup(hostName, type: InternetAddressType.IPv4);
    return addresses.first.address;
  }

  @override
  Future<bool> canBind(String address) async {
    try {
      final socket = await RawDatagramSocket.bind(InternetAddress(address), 0);
      socket.close();
      return true;
    } on SocketException {
      return false;
    }
  }
}

/// Proves that traffic goes through the tunnel and the server: a request that gets an answer
/// only when the server forwards it.
abstract interface class TunnelProbe {
  /// Whether an answer came back within [timeout].
  Future<bool> answers(Duration timeout);
}

/// A DNS query to a public resolver whose address is routed into the tunnel (the adapter's own
/// DNS server): Xray-core forwards it through the server, so an answer means the server path
/// works. A TCP connect would not prove it: the tunnel's network stack accepts every connection
/// at once, whether the server is reachable or not.
final class DnsTunnelProbe implements TunnelProbe {
  final String server;
  final String hostName;

  const DnsTunnelProbe(this.server, {this.hostName = 'www.google.com'});

  @override
  Future<bool> answers(Duration timeout) async {
    final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    try {
      final id = DateTime.now().microsecondsSinceEpoch & 0xffff;
      socket.send(dnsQuery(id, hostName), InternetAddress(server), 53);
      return await socket
          .where((event) => event == RawSocketEvent.read)
          .map((_) => socket.receive())
          .any((datagram) => datagram != null && datagram.data.length >= 2 && ((datagram.data[0] << 8) | datagram.data[1]) == id)
          .timeout(timeout, onTimeout: () => false);
    } finally {
      socket.close();
    }
  }

  /// A DNS query for the A record of [hostName] with the identifier [id].
  static List<int> dnsQuery(int id, String hostName) => [
    id >> 8, id & 0xff, // identifier
    0x01, 0x00, // recursion desired
    0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, // one question
    for (final label in hostName.split('.')) ...[label.length, ...label.codeUnits],
    0x00,
    0x00, 0x01, // type A
    0x00, 0x01, // class IN
  ];
}
