import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:duality/core/services/vpn/tunnel/tunnel_status.dart';
import 'package:duality/core/services/vpn/windows/tunnel_log.dart';
import 'package:duality/core/services/vpn/windows/windows_commands.dart';
import 'package:duality/core/services/vpn/windows/windows_network.dart';
import 'package:duality/core/services/vpn/windows/windows_network_parsers.dart';
import 'package:duality/core/services/vpn/windows/windows_tunnel_adapter.dart';
import 'package:duality/core/services/vpn/windows/windows_tunnel_paths.dart';
import 'package:duality/core/services/vpn/windows/windows_tunnel_platform.dart';
import 'package:duality/core/services/vpn/windows/xray_process.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';
import 'package:flutter_test/flutter_test.dart';

/// Windows as the tunnel sees it: the adapter exists while a fake xray.exe runs.
final class _FakeWindows implements CommandRunner, NetworkLookup, XrayLauncher, TunnelProbe {
  final List<ProcessCommand> commands = [];
  final List<_FakeXray> started = [];
  String defaultRouteAddress = '192.168.1.20';
  bool hasDefaultRoute = true;
  Map<String, String> interfaceNames = {'192.168.1.20': 'Wi-Fi', '10.0.0.7': 'Ethernet'};
  bool adapterAppears = true;
  /// A netsh argument that makes the command that carries it fail.
  String? failingArgument;

  bool get adapterExists => abandonedAdapter || (adapterAppears && started.any((xray) => !xray.ended));

  /// The adapter of an app that ended without disconnecting: there, with no xray.exe.
  bool abandonedAdapter = false;

  /// What tasklist answers for xray.exe.
  String tasklistOutput = 'INFO: No tasks are running which match the specified criteria.';

  /// The routes the tunnel set and has not deleted yet, by prefix.
  final Set<String> routes = {};
  final List<String> scripts = [];
  final List<ProcessCommand> pnputil = [];
  String leftoverDevicesOutput = '';

  /// Listing the interfaces throws (a command that cannot be started) while this is set.
  bool listingFails = false;
  bool probeAnswers = true;
  int probes = 0;

  @override
  Future<CommandResult> run(ProcessCommand command) async {
    commands.add(command);
    if (command == WindowsTunnelAdapter.listInterfaces) {
      if (listingFails) throw const ProcessException('netsh', [], 'cannot start');
      return CommandResult(0, adapterExists ? ' 47   1  65535  connected  ${WindowsTunnelAdapter.name}\n' : '');
    }
    if (command == WindowsTunnelAdapter.printDefaultRoutes) {
      return CommandResult(0, hasDefaultRoute ? '          0.0.0.0          0.0.0.0      192.168.1.1     $defaultRouteAddress     35\n' : '');
    }
    if (command.executable == 'netsh' && command.arguments.first == '-f') {
      scripts.add(File(command.arguments[1]).readAsStringSync());
      var failed = false;
      for (final line in scripts.last.split('\r\n')) {
        final result = await run(ProcessCommand('netsh', line.split(' ')));
        if (!result.succeeded && !line.contains(' delete ')) failed = true;
      }
      return CommandResult(failed ? 1 : 0, '');
    }
    if (command == WindowsTunnelAdapter.printRoutes) {
      return CommandResult(0, [
        for (final prefix in routes)
          if (prefix == 'prefix=0.0.0.0/1' || prefix == 'prefix=128.0.0.0/1')
            '  ${prefix.substring(7, prefix.length - 2)}        128.0.0.0         On-link      ${WindowsTunnelAdapter.ipv4Address}      1',
      ].join('\n'));
    }
    if (command == WindowsTunnelAdapter.listXrayProcesses) {
      return CommandResult(0, tasklistOutput);
    }
    if (command.executable == 'pnputil') {
      pnputil.add(command);
      return CommandResult(0, command.arguments.first == '/enum-devices' ? leftoverDevicesOutput : '');
    }
    if (command.executable == 'netsh') {
      final prefix = command.arguments.where((argument) => argument.startsWith('prefix=')).firstOrNull;
      final fails = failingArgument != null && command.arguments.contains(failingArgument) && command.arguments.contains('add');
      if (prefix != null && command.arguments.contains('add') && !fails) routes.add(prefix);
      if (prefix != null && command.arguments.contains('delete')) routes.remove(prefix);
      // What clear() deletes is not there: netsh fails, which the tunnel expects.
      if (command.arguments.contains('delete')) return const CommandResult(1, 'Element not found.');
      return CommandResult(fails ? 1 : 0, fails ? 'Element not found.' : 'Ok.');
    }
    return const CommandResult(0, '');
  }

  @override
  Future<List<NamedInterface>> interfaces() async => [
    for (final entry in interfaceNames.entries) NamedInterface(entry.value, [entry.key]),
  ];

  @override
  Future<String> ipv4Of(String hostName) async => '198.51.100.20';

  @override
  Future<bool> canBind(String address) async => true;

  @override
  Future<bool> answers(Duration timeout) async {
    probes += 1;
    return probeAnswers;
  }

  @override
  Future<XrayRun> start(String configPath) async {
    final xray = _FakeXray(started.length + 100, jsonDecode(File(configPath).readAsStringSync()), this);
    started.add(xray);
    return xray;
  }
}

final class _FakeXray implements XrayRun {
  @override
  final int pid;
  final Map<String, dynamic> config;
  final Completer<int> _exit = Completer();
  bool killed = false;

  /// A process that does not end when it is terminated (one stuck in a driver call).
  bool unkillable = false;

  /// The commands the tunnel had run when it asked this process to end.
  List<ProcessCommand>? commandsAtKill;

  final _FakeWindows _windows;

  _FakeXray(this.pid, this.config, this._windows);

  bool get ended => _exit.isCompleted;

  /// The process ends without being asked (a crash).
  void crash() => _exit.complete(2);

  @override
  Future<int> get exitCode => _exit.future;

  @override
  void kill() {
    killed = true;
    commandsAtKill = List.of(_windows.commands);
    if (!unkillable && !_exit.isCompleted) _exit.complete(1);
  }
}

ConfigWithOutbound _config() => ConfigWithOutbound(
  outboundSettings: {
    'config': jsonEncode({
      'data': {
        'outbounds': [
          {
            'protocol': 'trojan',
            'tag': 'straight_a',
            'settings': {
              'servers': [
                {'address': 'node.example.net', 'port': 443, 'password': 'p'},
              ],
            },
          },
        ],
      },
    }),
  },
);

void main() {
  late Directory data;
  late _FakeWindows windows;
  late WindowsTunnelPlatform tunnel;
  var now = DateTime(2026, 12, 8, 12);

  setUp(() {
    data = Directory.systemTemp.createTempSync('windows_tunnel_test');
    windows = _FakeWindows();
    final paths = WindowsTunnelPaths(binDirectory: data.path, dataDirectory: data.path);
    tunnel = WindowsTunnelPlatform(
      paths: paths,
      commands: windows,
      network: windows,
      xray: windows,
      probe: windows,
      log: TunnelLog('${data.path}/tunnel.log'),
      probeTimeout: const Duration(milliseconds: 300),
      networkCheckInterval: const Duration(milliseconds: 50),
      adapterTimeout: const Duration(seconds: 1),
      now: () => now,
    );
  });

  tearDown(() => data.deleteSync(recursive: true));

  test('connect: the configuration is bound to the adapter of the default route and the adapter is set up', () async {
    final statuses = <TunnelState>[];
    tunnel.statusChanges.listen((status) => statuses.add(status.state));
    await tunnel.connect(_config());

    expect(await tunnel.currentStatus(), TunnelStatus(TunnelState.connected, connectedSince: now));
    final config = windows.started.single.config;
    final outbound = (config['outbounds'] as List).first as Map<String, dynamic>;
    expect(outbound['streamSettings']['sockopt'], {'interface': 'Wi-Fi'});
    expect(outbound['settings']['servers'][0]['address'], '198.51.100.20');
    expect(windows.scripts.single, WindowsTunnelAdapter.script([...WindowsTunnelAdapter.clear(), ...WindowsTunnelAdapter.configure()]),
        reason: 'one netsh process for all address, DNS and route commands');
    expect(windows.routes, hasLength(4));
    expect(windows.probes, greaterThanOrEqualTo(1), reason: 'connected only after an answer through the server');
    await pumpEventQueue();
    expect(statuses, [TunnelState.connecting, TunnelState.connected]);
    await tunnel.disconnect();
  });

  test('a desktop does not abandon connecting when the window loses focus', () {
    expect(tunnel.abandonsConnectingInBackground, isFalse);
  });

  test('disconnect ends xray.exe and waits for the adapter to go', () async {
    await tunnel.connect(_config());
    await tunnel.disconnect();
    await tunnel.settled;
    expect(windows.started.single.killed, isTrue);
    expect(windows.adapterExists, isFalse);
    expect(await tunnel.currentStatus(), TunnelStatus.disconnected);
  });

  test('the routes come off before xray.exe is ended', () async {
    await tunnel.connect(_config());
    expect(windows.routes, hasLength(4));
    await tunnel.disconnect();
    await tunnel.settled;
    final atKill = windows.started.single.commandsAtKill!;
    for (final command in WindowsTunnelAdapter.clear()) {
      expect(atKill, contains(command), reason: '$command ran before the kill');
    }
    expect(windows.routes, isEmpty);
  });

  test('an xray.exe that does not end leaves no route pointing at its adapter, and disconnect still completes', () async {
    await tunnel.connect(_config());
    windows.started.single.unkillable = true;
    await tunnel.disconnect().timeout(const Duration(seconds: 40));
    expect(windows.started.single.ended, isFalse, reason: 'the process lingers');
    expect(windows.routes, isEmpty, reason: 'traffic falls back to the default route of the computer');
    expect(await tunnel.currentStatus(), TunnelStatus.disconnected);
  }, timeout: const Timeout(Duration(minutes: 1)));

  test('disconnect reports the tunnel down as soon as the routes are off, before xray.exe has ended', () async {
    await tunnel.connect(_config());
    windows.started.single.unkillable = true;
    final statuses = <TunnelState>[];
    tunnel.statusChanges.listen((status) => statuses.add(status.state));
    await tunnel.disconnect().timeout(const Duration(seconds: 2));
    expect(await tunnel.currentStatus(), TunnelStatus.disconnected);
    expect(windows.routes, isEmpty);
    expect(windows.started.single.ended, isFalse, reason: 'ending the process goes on afterwards');
    await pumpEventQueue();
    expect(statuses, [TunnelState.disconnecting, TunnelState.disconnected]);
  });

  test('a connect right after a disconnect waits for the previous xray.exe to end first', () async {
    await tunnel.connect(_config());
    await tunnel.disconnect();
    await tunnel.connect(_config());
    expect(windows.started.first.ended, isTrue);
    expect(windows.started.where((xray) => !xray.ended).length, 1);
    await tunnel.disconnect();
  });

  test('a teardown that fails does not keep the next connect from coming up', () async {
    await tunnel.connect(_config());
    windows.listingFails = true;
    await tunnel.disconnect();
    await tunnel.settled; // completes although ending the tunnel failed
    windows.listingFails = false;
    await tunnel.connect(_config());
    expect((await tunnel.currentStatus()).state, TunnelState.connected);
    await tunnel.disconnect();
  });

  test('no answer through the server: the connect fails instead of reporting a tunnel that carries nothing', () async {
    windows.probeAnswers = false;
    await expectLater(tunnel.connect(_config()), throwsA(isA<TunnelStartException>()));
    expect(await tunnel.currentStatus(), TunnelStatus.disconnected);
    expect(windows.routes, isEmpty);
    await tunnel.settled;
  });

  test('the leftover device entries of Xray-core adapters are removed, others are not', () async {
    windows.leftoverDevicesOutput = '''
Microsoft PnP Utility

Instance ID:                SWD\\WINTUN\\{11111111-2222-3333-4444-555555555555}
Device Description:         Xray Tunnel
Class Name:                 Net
Status:                     Disconnected

Instance ID:                SWD\\WINTUN\\{66666666-7777-8888-9999-000000000000}
Device Description:         WireGuard Tunnel
Class Name:                 Net
Status:                     Disconnected
''';
    await tunnel.removeLeftoverDevices();
    expect(windows.pnputil.map((command) => command.toString()), [
      'pnputil /enum-devices /disconnected /class Net',
      'pnputil /remove-device SWD\\WINTUN\\{11111111-2222-3333-4444-555555555555}',
    ]);
  });

  test('at start, the routes of an adapter left by an app that ended without disconnecting come off', () async {
    windows.abandonedAdapter = true;
    for (final command in WindowsTunnelAdapter.configure()) {
      await windows.run(command);
    }
    expect(windows.routes, hasLength(4));
    await tunnel.cleanUpAtStartup();
    expect(windows.routes, isEmpty, reason: 'traffic goes the direct way while Windows removes the adapter');
  });

  test('at start, an adapter that an xray.exe still runs keeps its routes', () async {
    windows.abandonedAdapter = true;
    windows.tasklistOutput = '"xray.exe","5008","Console","1","41,208 K"';
    for (final command in WindowsTunnelAdapter.configure()) {
      await windows.run(command);
    }
    await tunnel.cleanUpAtStartup();
    expect(windows.routes, hasLength(4));
  });

  test('at start, without an adapter, nothing is taken off', () async {
    await tunnel.cleanUpAtStartup();
    expect(windows.scripts, isEmpty);
    expect(windows.commands, isNot(contains(WindowsTunnelAdapter.listXrayProcesses)));
  });

  test('a failing netsh command fails the connect and leaves nothing running', () async {
    windows.failingArgument = 'prefix=0.0.0.0/1';
    await expectLater(tunnel.connect(_config()), throwsA(isA<TunnelStartException>()));
    expect(windows.started.single.killed, isTrue);
    expect(await tunnel.currentStatus(), TunnelStatus.disconnected);
  });

  test('an adapter that never appears fails the connect', () async {
    windows.adapterAppears = false;
    await expectLater(tunnel.connect(_config()), throwsA(isA<TunnelStartException>()));
    expect(await tunnel.currentStatus(), TunnelStatus.disconnected);
  });

  test('no default route: no connect', () async {
    windows.interfaceNames = {};
    await expectLater(tunnel.connect(_config()), throwsA(isA<TunnelStartException>()));
    expect(windows.started, isEmpty);
  });

  test('a crash of xray.exe is followed by a restart; the connection time stays', () async {
    await tunnel.connect(_config());
    final since = (await tunnel.currentStatus()).connectedSince;
    now = now.add(const Duration(minutes: 3));
    windows.started.single.crash();
    await _until(() async => windows.started.length == 2 && (await tunnel.currentStatus()).state == TunnelState.connected);
    expect((await tunnel.currentStatus()).connectedSince, since);
    await tunnel.disconnect();
  });

  test('a move of the default route to another adapter restarts xray.exe bound to it', () async {
    await tunnel.connect(_config());
    windows.defaultRouteAddress = '10.0.0.7';
    await _until(() async => windows.started.length == 2 && (await tunnel.currentStatus()).state == TunnelState.connected);
    expect(windows.started.first.killed, isTrue);
    final outbound = (windows.started.last.config['outbounds'] as List).first as Map<String, dynamic>;
    expect(outbound['streamSettings']['sockopt'], {'interface': 'Ethernet'});
    await tunnel.disconnect();
  });

  test('when the network comes back after it was gone, xray.exe starts afresh', () async {
    await tunnel.connect(_config());
    windows.hasDefaultRoute = false;
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(windows.started.length, 1, reason: 'without a way out the tunnel waits');
    windows.hasDefaultRoute = true;
    await _until(() async => windows.started.length == 2 && (await tunnel.currentStatus()).state == TunnelState.connected);
    expect(windows.started.first.killed, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(windows.started.length, 2, reason: 'one restart, not one per check');
    await tunnel.disconnect();
  });

  test('a second connect replaces the running tunnel', () async {
    await tunnel.connect(_config());
    await tunnel.connect(_config());
    expect(windows.started.length, 2);
    expect(windows.started.first.killed, isTrue);
    expect(windows.started.where((xray) => !xray.ended).length, 1);
    await tunnel.disconnect();
  });
}

Future<void> _until(Future<bool> Function() condition) async {
  for (var i = 0; i < 100; i++) {
    if (await condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  fail('the condition did not hold within 2 s');
}
