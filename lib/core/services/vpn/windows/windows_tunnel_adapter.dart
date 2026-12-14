import 'package:duality/core/services/vpn/windows/windows_commands.dart';

/// The Wintun adapter Xray-core creates for the tunnel, and the Windows commands that give it
/// addresses, DNS servers and routes.
///
/// Every setting is made on the adapter itself and in the active store only: nothing outlives
/// the adapter. When xray.exe ends (stopped, crashed, killed with the app), Wintun removes the
/// adapter and Windows drops its addresses, routes and DNS servers with it. The default route
/// of the computer is never touched: the two halves 0.0.0.0/1 and 128.0.0.0/1 are more
/// specific than it, so they win while the adapter exists (the same for IPv6 with ::/1 and
/// 8000::/1).
final class WindowsTunnelAdapter {
  /// The name Xray-core gives the adapter (`settings.name` of its `tun` inbound).
  static const name = 'DualityTunnel';

  /// The adapter's IPv4 address in a /30 of its own.
  static const ipv4Address = '10.233.233.2';
  static const ipv4Mask = '255.255.255.252';

  /// A unique local IPv6 address, so that IPv6 traffic enters the tunnel too instead of
  /// leaving next to it. Where the server has no IPv6 route, IPv6 connections fail and apps
  /// fall back to IPv4, as on Android.
  static const ipv6Address = 'fdfe:dcba:9876::2/126';
  static const _ipv6AddressOnly = 'fdfe:dcba:9876::2';

  /// The DNS servers set on the adapter. Their addresses are routed into the tunnel, so the
  /// queries reach them through the server. The same default as the Android app (8.8.8.8).
  static const dnsServers = ['8.8.8.8', '1.1.1.1'];

  static const _netsh = 'netsh';

  const WindowsTunnelAdapter._();

  /// Lists the IPv4 interfaces with their index and name (to see whether the adapter exists).
  static const listInterfaces = ProcessCommand(_netsh, ['interface', 'ipv4', 'show', 'interfaces']);

  /// Prints the IPv4 routes.
  static const printRoutes = ProcessCommand('route', ['print', '-4']);

  /// Prints the IPv4 routes to 0.0.0.0, the default routes among them.
  static const printDefaultRoutes = ProcessCommand('route', ['print', '-4', '0.0.0.0']);

  /// The commands that take away what [configure] adds, for an adapter that is reused: Xray-core
  /// opens an existing adapter of the same name instead of creating one, and Windows removes an
  /// adapter some seconds after xray.exe ended. They fail when there is nothing to take away,
  /// which is expected; their result is not checked.
  static List<ProcessCommand> clear() => [
    for (final prefix in ['0.0.0.0/1', '128.0.0.0/1'])
      ProcessCommand(_netsh, [
        'interface', 'ipv4', 'delete', 'route', 'prefix=$prefix', 'interface=$name', 'store=active',
      ]),
    for (final prefix in ['::/1', '8000::/1'])
      ProcessCommand(_netsh, [
        'interface', 'ipv6', 'delete', 'route', 'prefix=$prefix', 'interface=$name', 'store=active',
      ]),
    const ProcessCommand(_netsh, [
      'interface', 'ipv6', 'delete', 'address', 'interface=$name', 'address=$_ipv6AddressOnly',
      'store=active',
    ]),
  ];

  /// The commands that make the adapter carry all traffic, in the order they run.
  static List<ProcessCommand> configure() => [
    // The lowest metric: Windows asks the adapter's DNS servers first. No duplicate address
    // detection: the adapter is a point-to-point link of this computer, and while the check
    // runs (about a second) the address cannot be used.
    const ProcessCommand(_netsh, [
      'interface', 'ipv4', 'set', 'interface', 'interface=$name', 'metric=1', 'dadtransmits=0',
    ]),
    const ProcessCommand(_netsh, [
      'interface', 'ipv6', 'set', 'interface', 'interface=$name', 'metric=1', 'dadtransmits=0',
    ]),
    const ProcessCommand(_netsh, [
      'interface', 'ipv4', 'set', 'address', 'name=$name', 'source=static',
      'address=$ipv4Address', 'mask=$ipv4Mask', 'store=active',
    ]),
    const ProcessCommand(_netsh, [
      'interface', 'ipv6', 'add', 'address', 'interface=$name', 'address=$ipv6Address',
      'store=active',
    ]),
    ProcessCommand(_netsh, [
      'interface', 'ipv4', 'set', 'dnsservers', 'name=$name', 'source=static',
      'address=${dnsServers.first}', 'register=none', 'validate=no',
    ]),
    for (final (index, server) in dnsServers.skip(1).indexed)
      ProcessCommand(_netsh, [
        'interface', 'ipv4', 'add', 'dnsservers', 'name=$name', 'address=$server',
        'index=${index + 2}', 'validate=no',
      ]),
    for (final prefix in ['0.0.0.0/1', '128.0.0.0/1'])
      ProcessCommand(_netsh, [
        'interface', 'ipv4', 'add', 'route', 'prefix=$prefix', 'interface=$name',
        'nexthop=0.0.0.0', 'metric=1', 'store=active',
      ]),
    for (final prefix in ['::/1', '8000::/1'])
      ProcessCommand(_netsh, [
        'interface', 'ipv6', 'add', 'route', 'prefix=$prefix', 'interface=$name',
        'metric=1', 'store=active',
      ]),
  ];

  /// Runs the netsh commands written to [scriptPath] by [script] in one netsh process: one
  /// process start instead of one per command (each costs hundreds of milliseconds, more under
  /// x64 emulation on Windows on Arm).
  static ProcessCommand netshScript(String scriptPath) => ProcessCommand(_netsh, ['-f', scriptPath]);

  /// The netsh script of [commands]: one command per line, without the leading `netsh`.
  static String script(List<ProcessCommand> commands) =>
      [for (final command in commands) command.arguments.join(' ')].join('\r\n');

  /// Lists the network devices that are not present (pnputil, Windows 10 2004 and later).
  static const listDisconnectedNetDevices = ProcessCommand('pnputil', ['/enum-devices', '/disconnected', '/class', 'Net']);

  static ProcessCommand removeDevice(String instanceId) => ProcessCommand('pnputil', ['/remove-device', instanceId]);

  // Wintun leaves a device entry behind ("not present") when a process ends without closing its
  // adapter. Wintun removes them itself the next time an adapter is created, by a helper it
  // starts with rundll32; in the Windows on Arm virtual machine of the tunnel test that helper
  // fails, the entries pile up (140 after a day of tests) and creating the adapter gets slower
  // with each one. WindowsTunnelPlatform.removeLeftoverDevices removes the entries of Xray-core's
  // adapters ("Xray Tunnel") with [listDisconnectedNetDevices] and [removeDevice].

  /// Lists the running xray.exe processes, of any folder (tasklist, CSV without a header).
  static const listXrayProcesses = ProcessCommand('tasklist', ['/fi', 'imagename eq xray.exe', '/fo', 'csv', '/nh']);

  /// Stops an xray.exe left running from [xrayPath] by an app that could not stop it (one
  /// that ran without its job object). Other copies of Xray on the computer are not touched.
  static ProcessCommand stopLeftoverXray(String xrayPath) => ProcessCommand('powershell', [
    '-NoProfile',
    '-NonInteractive',
    '-Command',
    "Get-Process -Name xray -ErrorAction SilentlyContinue | "
        "Where-Object { \$_.Path -eq '${xrayPath.replaceAll("'", "''")}' } | "
        "Stop-Process -Force",
  ]);
}
