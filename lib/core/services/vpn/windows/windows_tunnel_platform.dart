import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:duality/core/services/vpn/tunnel/tunnel_platform.dart';
import 'package:duality/core/services/vpn/tunnel/tunnel_status.dart';
import 'package:duality/core/services/vpn/windows/tunnel_log.dart';
import 'package:duality/core/services/vpn/windows/tunnel_state_machine.dart';
import 'package:duality/core/services/vpn/windows/windows_commands.dart';
import 'package:duality/core/services/vpn/windows/windows_network.dart';
import 'package:duality/core/services/vpn/windows/windows_network_parsers.dart';
import 'package:duality/core/services/vpn/windows/windows_tunnel_adapter.dart';
import 'package:duality/core/services/vpn/windows/windows_tunnel_paths.dart';
import 'package:duality/core/services/vpn/windows/windows_xray_config.dart';
import 'package:duality/core/services/vpn/windows/xray_process.dart';
import 'package:duality/features/service_plan/domain/entities/connection_status.dart';

/// The tunnel could not be brought up.
final class TunnelStartException implements Exception {
  final String message;

  const TunnelStartException(this.message);

  @override
  String toString() => 'TunnelStartException: $message';
}

/// The tunnel of the Windows app: xray.exe from the official Xray-core release for Windows,
/// with its `tun` inbound on a Wintun adapter (README, "Windows").
///
/// 1. Finds the adapter of the default route and looks up the server host names.
/// 2. Writes the configuration ([WindowsXrayConfig]) and starts xray.exe, which creates the
///    adapter.
/// 3. Gives the adapter its addresses, DNS servers and routes ([WindowsTunnelAdapter]).
/// 4. Watches the process (restarts it when it ends on its own) and the default route (starts
///    Xray again on the new adapter when the computer changes network).
///
/// Stopping ends the process; Windows removes the adapter with everything set on it. The app
/// runs with administrator rights (runner.exe.manifest) and in a job object that ends xray.exe
/// with the app (child_process_job.cpp).
final class WindowsTunnelPlatform implements TunnelPlatform {
  final WindowsTunnelPaths _paths;
  final CommandRunner _commands;
  final NetworkLookup _network;
  final XrayLauncher _xray;
  final TunnelProbe _probe;
  final TunnelLog _log;
  final TunnelStateMachine _machine;
  final Duration _networkCheckInterval;
  final Duration _adapterTimeout;
  final Duration _probeTimeout;
  final DateTime Function() _now;

  final StreamController<TunnelStatus> _statusChanges = StreamController<TunnelStatus>.broadcast();
  Future<void> _queue = Future.value();
  _RunningTunnel? _running;

  /// Ending the xray.exe of a tunnel that was disconnected: its routes are already gone, so it
  /// runs after the disconnect has returned. The next connect waits for it.
  Future<void> _teardown = Future.value();
  Timer? _networkCheck;
  bool _checkingNetwork = false;

  WindowsTunnelPlatform({
    required WindowsTunnelPaths paths,
    required CommandRunner commands,
    required NetworkLookup network,
    required XrayLauncher xray,
    required TunnelProbe probe,
    required TunnelLog log,
    TunnelStateMachine? machine,
    Duration networkCheckInterval = const Duration(seconds: 3),
    Duration adapterTimeout = const Duration(seconds: 30),
    Duration probeTimeout = const Duration(seconds: 15),
    DateTime Function() now = DateTime.now,
  }) : _paths = paths,
       _commands = commands,
       _network = network,
       _xray = xray,
       _probe = probe,
       _log = log,
       _machine = machine ?? TunnelStateMachine(),
       _networkCheckInterval = networkCheckInterval,
       _adapterTimeout = adapterTimeout,
       _probeTimeout = probeTimeout,
       _now = now;

  /// The tunnel of the running app, with the files next to its executable.
  factory WindowsTunnelPlatform.forApp() => WindowsTunnelPlatform.withPaths(WindowsTunnelPaths.forApp());

  /// The tunnel with the operating system's commands and processes, for the given files.
  factory WindowsTunnelPlatform.withPaths(WindowsTunnelPaths paths) {
    final platform = WindowsTunnelPlatform(
      paths: paths,
      commands: const IoCommandRunner(),
      network: const IoNetworkLookup(),
      xray: IoXrayLauncher(paths),
      probe: DnsTunnelProbe(WindowsTunnelAdapter.dnsServers.first),
      log: TunnelLog(paths.tunnelLog),
    );
    platform._startup = platform.cleanUpAtStartup().then(
      (_) {},
      onError: (Object e) => platform._log.write('the cleanup at start failed: $e'),
    );
    return platform;
  }

  /// What the app does once when it starts, in the background ([cleanUpAtStartup]). A connect
  /// waits for it, for at most [_startupWait]: Wintun creating an adapter while pnputil removes
  /// device entries would wait for the same device installation lock.
  Future<void> _startup = Future.value();
  static const _startupWait = Duration(seconds: 15);

  /// After a crash: the routes of the tunnel adapter come off at once, then the device entries
  /// of earlier adapters are removed.
  Future<void> cleanUpAtStartup() async {
    await releaseAbandonedAdapter();
    await removeLeftoverDevices();
  }

  /// When the app ended without disconnecting (a crash, "End task"), its job object ended
  /// xray.exe, but Windows keeps the adapter, with its routes and DNS servers, for 15 to 30 s,
  /// and traffic goes into it and nowhere. When the adapter is there and no xray.exe runs (of
  /// any folder: one that runs may be serving it), its routes are taken off, so that traffic
  /// goes the direct way again while Windows removes the adapter.
  Future<void> releaseAbandonedAdapter() async {
    if (await _adapterIndex() == null) return;
    final processes = await _commands.run(WindowsTunnelAdapter.listXrayProcesses);
    if (!processes.succeeded || listsXrayProcess(processes.output)) return;
    await _clearAdapter();
    _log.write(
      'the adapter ${WindowsTunnelAdapter.name} of an app that ended without disconnecting was still there: '
      'its routes are off',
    );
  }

  /// Removes the device entries of Xray-core adapters that are no longer present (see the note
  /// in `WindowsTunnelAdapter`). Runs once, in the background, when the app starts.
  Future<void> removeLeftoverDevices() async {
    final clock = Stopwatch()..start();
    final listed = await _commands.run(WindowsTunnelAdapter.listDisconnectedNetDevices);
    if (!listed.succeeded) return;
    final leftovers = leftoverXrayAdapters(listed.output);
    for (final id in leftovers) {
      await _commands.run(WindowsTunnelAdapter.removeDevice(id));
    }
    if (leftovers.isNotEmpty) {
      _log.write('removed ${leftovers.length} leftover adapter entries in ${clock.elapsedMilliseconds} ms');
    }
  }

  @override
  Stream<TunnelStatus> get statusChanges => _statusChanges.stream;

  /// Completes when the xray.exe of the last disconnected tunnel has ended and Windows has
  /// removed its adapter (the part of a disconnect that runs after the disconnect returned).
  Future<void> get settled => _teardown;

  @override
  Future<TunnelStatus> currentStatus() async => _machine.status;

  @override
  bool get abandonsConnectingInBackground => false;

  @override
  Future<void> clearLastConfig() async {
    // Nothing is kept: the Windows app has no way to connect without the app running.
  }

  @override
  Future<void> connect(ConfigWithOutbound config) => _serially(() async {
    final source = WindowsXrayConfig.fromConnection(config);
    if (_machine.state != TunnelState.disconnected) {
      await _stop();
    }
    _machine.begin();
    _report();
    try {
      await _start(source);
    } on Object catch (e) {
      _log.write('connect failed: $e');
      _machine.failed();
      _report();
      rethrow;
    }
    _machine.up(_now());
    _report();
    _watchNetwork();
  });

  @override
  Future<void> disconnect() => _serially(_stop);

  /// Takes the routes off the adapter, which sends traffic directly again, and reports the
  /// tunnel down at once. Ending xray.exe and waiting for Windows to remove the adapter go on
  /// after that ([_teardown]); a connect that follows waits for them.
  Future<void> _stop() async {
    if (_machine.state == TunnelState.disconnected && _running == null) return;
    final clock = Stopwatch()..start();
    _machine.stopping();
    _report();
    _networkCheck?.cancel();
    _networkCheck = null;
    final running = _running;
    _running = null;
    if (running != null) {
      running.stopping = true;
      await _clearAdapter();
    }
    _machine.stopped();
    _report();
    _log.write('disconnected: routes removed after ${clock.elapsedMilliseconds} ms');
    if (running != null) {
      // The teardown future always completes without an error: a connect that follows waits
      // for it and must not fail because of it.
      _teardown = _end(running).then(
        (_) => _log.write('xray.exe ended and the adapter is gone ${clock.elapsedMilliseconds} ms after disconnect'),
        onError: (Object e) => _log.write('ending the disconnected tunnel failed: $e'),
      );
    }
  }

  /// Brings the tunnel up and makes it [_running].
  Future<void> _start(WindowsXrayConfig source) async {
    final clock = Stopwatch()..start();
    await _startup.timeout(_startupWait, onTimeout: () {
      _log.write('the cleanup at start was still running after ${_startupWait.inSeconds} s; connecting anyway');
    });
    await _teardown.timeout(const Duration(seconds: 30), onTimeout: () {
      _log.write('the previous tunnel was still being ended after 30 s; connecting anyway');
    });
    final route = await _defaultRoute();
    if (route == null) {
      throw const TunnelStartException('the computer has no default route: no network');
    }
    final interfaces = await _network.interfaces();
    final physicalInterface = interfaceNameFor(route.interfaceAddress, interfaces);
    if (physicalInterface == null) {
      throw TunnelStartException('no adapter has the address ${route.interfaceAddress}');
    }

    final lookedUp = <String, String>{
      for (final host in source.hostNamesToLookUp) host: await _lookUp(host),
    };
    final document = source.render(physicalInterface: physicalInterface, lookedUp: lookedUp);
    final configFile = File(_paths.xrayConfig);
    configFile.parent.createSync(recursive: true);
    configFile.writeAsStringSync(jsonEncode(document), flush: true);
    _log.write('starting xray.exe; traffic leaves through "$physicalInterface" (${route.interfaceAddress})');

    await _stopLeftoverAdapter();
    final prepared = clock.elapsedMilliseconds;
    final run = await _xray.start(configFile.path);
    final running = _RunningTunnel(run, physicalInterface, source);
    unawaited(run.exitCode.then((code) => _onExit(running, code)));
    try {
      await _waitForAdapter(running);
      final adapterUp = clock.elapsedMilliseconds;
      await _configureAdapter();
      final configured = clock.elapsedMilliseconds;
      // Traffic sent before the address is usable fails at once.
      final usable = await _until(
        () => _network.canBind(WindowsTunnelAdapter.ipv4Address),
        const Duration(seconds: 5),
      );
      if (!usable) {
        _log.write('the address ${WindowsTunnelAdapter.ipv4Address} is not usable 5 s after it was set');
      }
      final answered = await _probeThroughServer();
      if (!answered) {
        throw TunnelStartException('no answer through the server ${_probeTimeout.inSeconds} s after the tunnel came up');
      }
      _log.write(
        'connected (xray.exe pid ${run.pid}): prepared $prepared ms, adapter ${adapterUp - prepared} ms, '
        'routes and DNS ${configured - adapterUp} ms, first answer through the server '
        '${clock.elapsedMilliseconds - configured} ms, total ${clock.elapsedMilliseconds} ms',
      );
    } on Object {
      await _end(running);
      rethrow;
    }
    _running = running;
  }

  /// Gives the adapter its addresses, DNS servers and routes in one netsh process; when the
  /// routes are not there afterwards, the commands run one by one so that the failing one is
  /// named.
  Future<void> _configureAdapter() async {
    await _runScript(WindowsTunnelAdapter.script([...WindowsTunnelAdapter.clear(), ...WindowsTunnelAdapter.configure()]));
    final routes = await _commands.run(WindowsTunnelAdapter.printRoutes);
    if (hasHalfRoutes(routes.output, WindowsTunnelAdapter.ipv4Address)) return;
    for (final command in WindowsTunnelAdapter.configure()) {
      final result = await _commands.run(command);
      if (!result.succeeded) {
        throw TunnelStartException('"$command" failed (${result.exitCode}): ${result.output.trim()}');
      }
    }
  }

  /// Deletes the routes and the IPv6 address of the adapter in one netsh process. Deleting
  /// what is not there fails, which is expected.
  Future<void> _clearAdapter() => _runScript(WindowsTunnelAdapter.script(WindowsTunnelAdapter.clear()));

  Future<void> _runScript(String script) async {
    final file = File('${_paths.dataDirectory}${Platform.pathSeparator}netsh-script.txt');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(script, flush: true);
    await _commands.run(WindowsTunnelAdapter.netshScript(file.path));
  }

  /// Repeats the probe until an answer comes back through the server, for at most
  /// [_probeTimeout]: Xray-core may need a moment for its first connection to the server.
  Future<bool> _probeThroughServer() async {
    final deadline = DateTime.now().add(_probeTimeout);
    while (DateTime.now().isBefore(deadline)) {
      final left = deadline.difference(DateTime.now());
      if (await _probe.answers(left < const Duration(seconds: 2) ? left : const Duration(seconds: 2))) return true;
    }
    return false;
  }

  Future<String> _lookUp(String host) async {
    try {
      return await _network.ipv4Of(host);
    } on SocketException catch (e) {
      throw TunnelStartException('cannot look up the server $host: ${e.message}');
    }
  }

  /// An adapter of the same name left by an app that ended without its job object would be
  /// taken over by the new xray.exe with its old settings; the leftover process is stopped.
  Future<void> _stopLeftoverAdapter() async {
    if (!await _adapterIndex().then((index) => index != null)) return;
    // The adapter of a tunnel ended a moment ago goes by itself.
    if (await _until(() async => await _adapterIndex() == null, const Duration(seconds: 3))) return;
    _log.write('an adapter ${WindowsTunnelAdapter.name} is left from an earlier run: stopping its xray.exe');
    await _commands.run(WindowsTunnelAdapter.stopLeftoverXray(_paths.xrayExecutable));
    await _until(() async => await _adapterIndex() == null, const Duration(seconds: 5));
  }

  Future<void> _waitForAdapter(_RunningTunnel running) async {
    final appeared = await _until(() async {
      if (running.exited) {
        throw TunnelStartException('xray.exe ended while starting; see ${_paths.xrayLog}');
      }
      return await _adapterIndex() != null;
    }, _adapterTimeout);
    if (!appeared) {
      throw TunnelStartException('the adapter ${WindowsTunnelAdapter.name} did not appear in ${_adapterTimeout.inSeconds} s');
    }
  }

  Future<int?> _adapterIndex() async {
    final result = await _commands.run(WindowsTunnelAdapter.listInterfaces);
    return parseInterfaceIndexes(result.output)[WindowsTunnelAdapter.name];
  }

  Future<DefaultRoute?> _defaultRoute() async {
    final result = await _commands.run(WindowsTunnelAdapter.printDefaultRoutes);
    return parseDefaultRoute(result.output, excluded: {WindowsTunnelAdapter.ipv4Address});
  }

  /// Takes the routes off the adapter, so that no traffic is in flight through it, then ends
  /// the process and waits until Windows has removed the adapter. (In the Windows on Arm
  /// virtual machine of the tunnel test, an xray.exe ended while traffic went through its
  /// adapter once hung in the driver and never exited.)
  Future<void> _end(_RunningTunnel running) async {
    if (!running.stopping && !running.exited) {
      await _clearAdapter();
    }
    running.stopping = true;
    running.run.kill();
    await running.run.exitCode.timeout(const Duration(seconds: 5), onTimeout: () => -1);
    final removed = await _until(() async => await _adapterIndex() == null, const Duration(seconds: 20));
    if (!removed) {
      _log.write('the adapter ${WindowsTunnelAdapter.name} is still there 20 s after xray.exe ended');
    }
  }

  void _onExit(_RunningTunnel running, int code) {
    running.exited = true;
    if (running.stopping || !identical(running, _running)) return;
    _log.write('xray.exe ended on its own with code $code');
    unawaited(_serially(() async {
      if (!identical(running, _running)) return;
      switch (_machine.coreExited(_now())) {
        case CoreExitReaction.restart:
          _report();
          await _restart(running.source);
        case CoreExitReaction.giveUp:
          _log.write('xray.exe ended too often: the tunnel is down');
          _running = null;
          _networkCheck?.cancel();
          _report();
        case CoreExitReaction.ignore:
          break;
      }
    }));
  }

  /// Starts Xray again with the configuration of the running tunnel. The status is
  /// "connecting" until it is up.
  Future<void> _restart(WindowsXrayConfig source) async {
    final previous = _running;
    _running = null;
    if (previous != null && !previous.exited) await _end(previous);
    try {
      await _start(source);
      _machine.up(_now());
      _log.write('the tunnel is up again');
    } on Object catch (e) {
      _log.write('restart failed: $e');
      _machine.failed();
      _networkCheck?.cancel();
    }
    _report();
  }

  /// Every few seconds: the adapter of the default route. When it is another one than the
  /// one Xray's connections are bound to, or when the network comes back after it was gone,
  /// Xray is started again. Without a default route (the network is down) the tunnel waits.
  void _watchNetwork() {
    _networkCheck?.cancel();
    _networkCheck = Timer.periodic(_networkCheckInterval, (_) async {
      if (_checkingNetwork) return;
      _checkingNetwork = true;
      try {
        await _checkNetwork();
      } finally {
        _checkingNetwork = false;
      }
    });
  }

  Future<void> _checkNetwork() async {
    final running = _running;
    if (running == null || _machine.state != TunnelState.connected) return;
    final route = await _defaultRoute();
    if (route == null) {
      running.networkLost = true;
      return;
    }
    final name = interfaceNameFor(route.interfaceAddress, await _network.interfaces());
    if (name == null) return;
    if (name == running.physicalInterface && !running.networkLost) return;
    // After the network was gone, Xray is started afresh as well: its observatory marked the
    // servers dead while there was no way out, and the balancer of the backend's configuration
    // sends everything to its fallback (blackhole) until the next probe, up to 2 minutes later.
    _log.write(name == running.physicalInterface
        ? 'the network is back on "$name": restarting xray.exe'
        : 'the default route moved from "${running.physicalInterface}" to "$name": restarting xray.exe');
    await _serially(() async {
      if (!identical(running, _running) || !_machine.networkChanged()) return;
      _report();
      await _restart(running.source);
    });
  }

  void _report() => _statusChanges.add(_machine.status);

  Future<T> _serially<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then((_) {}, onError: (Object _) {});
    return result;
  }

  static Future<bool> _until(Future<bool> Function() condition, Duration timeout) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      if (await condition()) return true;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    return condition();
  }
}

/// The xray.exe of the tunnel that is up, the adapter its connections leave through, and the
/// configuration it was started from (to start it again).
final class _RunningTunnel {
  final XrayRun run;
  final String physicalInterface;
  final WindowsXrayConfig source;
  bool stopping = false;
  bool exited = false;

  /// The computer had no default route at some check since this run started.
  bool networkLost = false;

  _RunningTunnel(this.run, this.physicalInterface, this.source);
}
