/// Readers of the output of the Windows network commands of [WindowsTunnelAdapter]. They read
/// only the rows of numbers and addresses, which are the same in every display language of
/// Windows; headings and state words are translated and are ignored.
library;

/// The route Windows uses for traffic that no more specific route takes.
final class DefaultRoute {
  /// The next hop: an address, or a word such as "On-link" (translated).
  final String gateway;

  /// The address of the computer on the interface the route leaves through.
  final String interfaceAddress;

  final int metric;

  const DefaultRoute({required this.gateway, required this.interfaceAddress, required this.metric});
}

final _routeRow = RegExp(
  r'^\s*0\.0\.0\.0\s+0\.0\.0\.0\s+(\S+)\s+(\d{1,3}(?:\.\d{1,3}){3})\s+(\d+)\s*$',
);

/// The default route with the lowest metric in the output of `route print -4 0.0.0.0`, or
/// null when there is none. Routes through an interface with an address in [excluded] (the
/// tunnel adapter) are not taken.
DefaultRoute? parseDefaultRoute(String routePrint, {Set<String> excluded = const {}}) {
  DefaultRoute? best;
  for (final line in routePrint.split(RegExp(r'\r?\n'))) {
    final match = _routeRow.firstMatch(line);
    if (match == null) continue;
    final route = DefaultRoute(
      gateway: match.group(1)!,
      interfaceAddress: match.group(2)!,
      metric: int.parse(match.group(3)!),
    );
    if (excluded.contains(route.interfaceAddress)) continue;
    if (best == null || route.metric < best.metric) best = route;
  }
  return best;
}

final _interfaceRow = RegExp(r'^\s*(\d+)\s+(\d+)\s+(\d+)\s+\S+\s+(.+?)\s*$');

/// The interface names and their indexes in the output of
/// `netsh interface ipv4 show interfaces`.
Map<String, int> parseInterfaceIndexes(String netshInterfaces) => {
  for (final line in netshInterfaces.split(RegExp(r'\r?\n')))
    if (_interfaceRow.firstMatch(line) case final match?) match.group(4)!: int.parse(match.group(1)!),
};

/// A network interface as `NetworkInterface.list` reports it: the name Windows shows for the
/// adapter (its friendly name, the name Xray-core's `sockopt.interface` takes) and its
/// addresses.
final class NamedInterface {
  final String name;
  final List<String> addresses;

  const NamedInterface(this.name, this.addresses);
}

/// The name of the interface that has [address], or null.
String? interfaceNameFor(String address, List<NamedInterface> interfaces) {
  for (final interface in interfaces) {
    if (interface.addresses.contains(address)) return interface.name;
  }
  return null;
}

// pnputil writes `SWD\Wintun\{...}`, PowerShell's Get-PnpDevice `SWD\WINTUN\{...}`.
final _wintunInstance = RegExp(r'SWD\\WINTUN\\\{[0-9A-Fa-f-]+\}', caseSensitive: false);

/// The instance ids of Xray-core's Wintun adapters ("Xray Tunnel") in the output of
/// `pnputil /enum-devices /disconnected /class Net`, as written there. The labels are
/// translated; the instance id and the description that Xray-core gives its adapter are not.
List<String> leftoverXrayAdapters(String pnputilOutput) => [
  for (final block in pnputilOutput.split(RegExp(r'\r?\n\s*\r?\n')))
    if (_wintunInstance.firstMatch(block) case final match?)
      if (block.split(RegExp(r'\r?\n')).any((line) => line.trim().endsWith('Xray Tunnel')))
        match.group(0)!,
];

/// Whether the output of [WindowsTunnelAdapter.listXrayProcesses] (tasklist, CSV) lists an
/// xray.exe. Without one, tasklist writes a translated "no tasks" line.
bool listsXrayProcess(String tasklistOutput) => tasklistOutput.toLowerCase().contains('"xray.exe"');

final _tunnelRoute = RegExp(r'^\s*(0\.0\.0\.0|128\.0\.0\.0)\s+128\.0\.0\.0\s+\S+\s+(\d{1,3}(?:\.\d{1,3}){3})\s+\d+\s*$');

/// Whether the output of `route print -4` holds both half routes (0.0.0.0/1 and 128.0.0.0/1)
/// through the interface with [interfaceAddress].
bool hasHalfRoutes(String routePrint, String interfaceAddress) {
  final found = <String>{
    for (final line in routePrint.split(RegExp(r'\r?\n')))
      if (_tunnelRoute.firstMatch(line) case final match? when match.group(2) == interfaceAddress) match.group(1)!,
  };
  return found.containsAll(['0.0.0.0', '128.0.0.0']);
}
