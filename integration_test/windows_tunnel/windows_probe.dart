import 'dart:convert';
import 'dart:io';

/// The checks of the test, made the way a user's computer would show them: PowerShell's
/// network cmdlets, `route print` and curl.exe.
final class WindowsProbe {
  const WindowsProbe();

  /// Runs a PowerShell script and returns what it printed. Throws when it fails.
  Future<String> powershell(String script) async {
    final result = await Process.run('powershell', [
      '-NoProfile',
      '-NonInteractive',
      '-ExecutionPolicy',
      'Bypass',
      '-Command',
      "\$ProgressPreference='SilentlyContinue'; $script",
    ]);
    if (result.exitCode != 0) {
      throw ProbeException('PowerShell failed (${result.exitCode}): $script\n${result.stdout}${result.stderr}');
    }
    return '${result.stdout}'.trim();
  }

  Future<Object?> powershellJson(String script) async {
    final output = await powershell('$script | ConvertTo-Json -Compress -Depth 4');
    return output.isEmpty ? null : jsonDecode(output);
  }

  /// The routes, DNS servers and adapters, in a form that compares equal when nothing
  /// changed. Interfaces that come and go on their own (Teredo and the like) are left out.
  Future<NetworkSnapshot> snapshot() async {
    final routes = await powershell(
      r"Get-NetRoute -PolicyStore ActiveStore | Where-Object { $_.InterfaceAlias -notlike '*Teredo*' } | "
      r"ForEach-Object { '{0}|{1}|{2}|{3}' -f $_.DestinationPrefix,$_.NextHop,$_.InterfaceAlias,$_.RouteMetric } | Sort-Object",
    );
    final dns = await powershell(
      r"Get-DnsClientServerAddress | ForEach-Object { '{0}|{1}|{2}' -f $_.InterfaceAlias,$_.AddressFamily,($_.ServerAddresses -join ',') } | Sort-Object",
    );
    final adapters = await powershell(
      r"Get-NetAdapter -IncludeHidden | Where-Object { $_.Name -notlike '*Teredo*' } | ForEach-Object { '{0}|{1}' -f $_.Name,$_.Status } | Sort-Object",
    );
    return NetworkSnapshot(_lines(routes), _lines(dns), _lines(adapters));
  }

  static List<String> _lines(String text) =>
      text.split(RegExp(r'\r?\n')).map((line) => line.trim()).where((line) => line.isNotEmpty).toList();

  Future<bool> adapterExists(String name) async =>
      await powershell("@(Get-NetAdapter -Name '$name' -IncludeHidden -ErrorAction SilentlyContinue).Count") != '0';

  /// The interface Windows picks to reach [address].
  Future<String> routeInterfaceFor(String address) => powershell(
    "(Find-NetRoute -RemoteIPAddress '$address' -ErrorAction Stop | Where-Object { \$_.InterfaceAlias } | Select-Object -First 1).InterfaceAlias",
  );

  /// Whether `route print` still shows the tunnel's half routes (0.0.0.0/1, 128.0.0.0/1).
  Future<bool> routesThroughTunnel() async {
    final result = await Process.run('route', ['print', '-4']);
    return RegExp(r'^\s*(0\.0\.0\.0|128\.0\.0\.0)\s+128\.0\.0\.0\s', multiLine: true).hasMatch('${result.stdout}');
  }

  /// The DNS servers set on an interface, IPv4.
  Future<List<String>> dnsServersOf(String interfaceAlias) async => _lines(
    await powershell(
      "(Get-DnsClientServerAddress -InterfaceAlias '$interfaceAlias' -AddressFamily IPv4 -ErrorAction SilentlyContinue).ServerAddresses",
    ),
  );

  /// Whether the computer has a default IPv6 route through a network (not only local ones).
  Future<bool> hasIpv6DefaultRoute() async =>
      await powershell(
        r"@(Get-NetRoute -DestinationPrefix '::/0' -ErrorAction SilentlyContinue | Where-Object { $_.NextHop -ne '::' }).Count",
      ) !=
      '0';

  /// An HTTPS request with curl.exe. Returns the HTTP status, or null when there was no answer.
  Future<int?> httpStatus(String url, {Duration timeout = const Duration(seconds: 10), bool ipv6 = false}) async {
    final result = await Process.run('curl.exe', [
      '-s',
      '-o',
      'NUL',
      '-w',
      '%{http_code}',
      '--max-time',
      '${timeout.inSeconds}',
      if (ipv6) '-6',
      url,
    ]);
    final code = int.tryParse('${result.stdout}'.trim());
    return code == null || code == 0 ? null : code;
  }

  /// Resolves [name] with the DNS client of Windows, after clearing its cache.
  Future<bool> resolves(String name) async {
    final output = await powershell(
      "Clear-DnsClientCache; @(Resolve-DnsName -Name '$name' -Type A -DnsOnly -ErrorAction SilentlyContinue | Where-Object { \$_.IPAddress }).Count",
    );
    return output != '0';
  }

  /// The processes started from [path].
  Future<int> processCount(String path) async => int.parse(
    await powershell(
      "@(Get-Process -ErrorAction SilentlyContinue | Where-Object { \$_.Path -eq '${path.replaceAll("'", "''")}' }).Count",
    ),
  );

  Future<int> handleCount(int pid) async => int.parse(await powershell('(Get-Process -Id $pid).HandleCount'));

  /// The name of the adapter with the default IPv4 route and its address.
  Future<({String name, String address})> physicalInterface() async {
    final json = await powershellJson(
      r"$r = Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object { $_.RouteMetric + (Get-NetIPInterface -InterfaceIndex $_.InterfaceIndex -AddressFamily IPv4).InterfaceMetric } | Select-Object -First 1; "
      r"[pscustomobject]@{ name = $r.InterfaceAlias; address = (Get-NetIPAddress -InterfaceIndex $r.InterfaceIndex -AddressFamily IPv4 | Select-Object -First 1).IPAddress }",
    ) as Map<String, dynamic>;
    return (name: json['name'] as String, address: json['address'] as String);
  }

  Future<void> setAdapterEnabled(String name, {required bool enabled}) => powershell(
    "${enabled ? 'Enable' : 'Disable'}-NetAdapter -Name '$name' -Confirm:\$false",
  );

  /// The default IPv4 route of the adapter [alias], as a PowerShell expression that re-creates it.
  Future<String> defaultRouteRestoreCommand(String alias) async {
    final json = await powershellJson(
      "Get-NetRoute -DestinationPrefix '0.0.0.0/0' -InterfaceAlias '$alias' -PolicyStore ActiveStore | Select-Object -First 1 NextHop,InterfaceIndex,RouteMetric",
    ) as Map<String, dynamic>;
    return "if (-not (Get-NetRoute -DestinationPrefix '0.0.0.0/0' -InterfaceIndex ${json['InterfaceIndex']} -ErrorAction SilentlyContinue)) "
        "{ New-NetRoute -DestinationPrefix '0.0.0.0/0' -InterfaceIndex ${json['InterfaceIndex']} -NextHop '${json['NextHop']}' "
        "-RouteMetric ${json['RouteMetric']} -PolicyStore ActiveStore | Out-Null }";
  }

  Future<void> removeDefaultRoute(String alias) => powershell(
    "Remove-NetRoute -DestinationPrefix '0.0.0.0/0' -InterfaceAlias '$alias' -Confirm:\$false",
  );

  /// Runs [script] [after] from now in a process of its own, so that what it restores comes
  /// back even when the test itself dies.
  Future<void> runLater(String script, Duration after) => Process.start(
    'powershell',
    ['-NoProfile', '-NonInteractive', '-Command', 'Start-Sleep -Seconds ${after.inSeconds}; $script'],
    mode: ProcessStartMode.detached,
  );

  /// Enables the adapter [after] from now in a process of its own, so that the network comes
  /// back even when the test itself dies while the adapter is disabled.
  Future<void> enableAdapterLater(String name, Duration after) => Process.start(
    'powershell',
    [
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      "Start-Sleep -Seconds ${after.inSeconds}; Enable-NetAdapter -Name '$name' -Confirm:\$false",
    ],
    mode: ProcessStartMode.detached,
  );
}

final class ProbeException implements Exception {
  final String message;

  const ProbeException(this.message);

  @override
  String toString() => message;
}

final class NetworkSnapshot {
  final List<String> routes;
  final List<String> dnsServers;
  final List<String> adapters;

  const NetworkSnapshot(this.routes, this.dnsServers, this.adapters);

  /// The lines that are in one snapshot and not in the other, empty when they are the same.
  List<String> differencesFrom(NetworkSnapshot before) => [
    ..._diff('route', before.routes, routes),
    ..._diff('dns', before.dnsServers, dnsServers),
    ..._diff('adapter', before.adapters, adapters),
  ];

  static List<String> _diff(String kind, List<String> before, List<String> after) => [
    for (final line in before.toSet().difference(after.toSet())) '$kind gone: $line',
    for (final line in after.toSet().difference(before.toSet())) '$kind new: $line',
  ];

  String describe() => [
    '# routes',
    ...routes,
    '# dns',
    ...dnsServers,
    '# adapters',
    ...adapters,
  ].join('\n');
}
