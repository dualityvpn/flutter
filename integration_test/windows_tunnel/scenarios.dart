import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:duality/core/services/vpn/tunnel/tunnel_status.dart';
import 'package:duality/core/services/vpn/windows/windows_tunnel_adapter.dart';
import 'package:duality/core/services/vpn/windows/windows_tunnel_paths.dart';
import 'package:duality/core/services/vpn/windows/windows_tunnel_platform.dart';

import 'test_configs.dart';
import 'test_server.dart';
import 'windows_probe.dart';

/// The address the traffic checks go to: an HTTPS endpoint by IP address, so that the
/// server's access log shows it as `1.1.1.1:443` whatever DNS does.
const _probeUrl = 'https://1.1.1.1/cdn-cgi/trace';
const _probeTarget = '1.1.1.1:443';

final class ScenarioFailure implements Exception {
  final String message;

  const ScenarioFailure(this.message);

  @override
  String toString() => message;
}

void check(bool condition, String message) {
  if (!condition) throw ScenarioFailure(message);
}

enum Outcome { passed, failed, notApplicable, notRun }

final class ScenarioResult {
  final String id;
  final String title;
  final Outcome outcome;
  final Duration duration;
  final List<String> notes;

  const ScenarioResult(this.id, this.title, this.outcome, this.duration, this.notes);

  Map<String, Object> toJson() => {
    'id': id,
    'title': title,
    'outcome': outcome.name,
    'seconds': duration.inMilliseconds / 1000,
    'notes': notes,
  };
}

/// A scenario says "not applicable" with this.
final class NotApplicable implements Exception {
  final String reason;

  const NotApplicable(this.reason);
}

final class TestOptions {
  /// The folder with xray.exe, wintun.dll and the geo databases (windows/tunnel).
  final String binDirectory;

  /// Where the test writes the server, the tunnel's data and its report.
  final String workDirectory;

  /// How long the stability scenario holds the tunnel.
  final Duration hold;

  /// How many times the connect-disconnect scenario cycles.
  final int cycles;

  /// The test build of the app (integration_test/windows_tunnel/app_main.dart), for the scenario
  /// that kills the app. Null skips it.
  final String? appExecutable;

  /// Only these scenarios, when not empty.
  final Set<String> only;

  /// How the network change scenario changes the network.
  final NetworkChange networkChange;

  /// How many connect-disconnect-reconnect rounds the timing scenario measures.
  final int timingCycles;

  const TestOptions({
    required this.binDirectory,
    required this.workDirectory,
    this.hold = const Duration(minutes: 10),
    this.cycles = 20,
    this.appExecutable,
    this.only = const {},
    this.networkChange = NetworkChange.route,
    this.timingCycles = 10,
  });
}

/// How the network change scenario takes the network away for a while.
enum NetworkChange {
  /// The default route of the physical adapter is removed and added again: the computer loses
  /// its way out, as when a Wi-Fi network drops, while the adapter stays.
  route,

  /// The physical adapter is disabled and enabled. On the Windows on Arm virtual machine of
  /// UTM this crashed Windows (bugcheck 0x50 in the VirtIO network driver), so it is not the
  /// default.
  adapter,
}

typedef _Scenario = ({String id, String title, Future<void> Function(List<String> notes) run, Duration timeout});

/// Runs the scenarios in order against the real tunnel code ([WindowsTunnelPlatform]) and a
/// local server, and writes the report. The network is restored after each scenario that
/// failed, and at the end in any case.
final class TunnelScenarios {
  final TestOptions options;
  final WindowsProbe probe;
  final void Function(String) say;

  late final WindowsTunnelPaths paths;
  late final WindowsTunnelPlatform tunnel;
  late final TestServer server;
  late final TunnelTestConfigs configs;
  late final String physicalInterface;
  late final NetworkSnapshot baseline;

  TunnelScenarios(this.options, {this.probe = const WindowsProbe(), required this.say});

  Future<List<ScenarioResult>> run() async {
    final work = Directory(options.workDirectory)..createSync(recursive: true);
    paths = WindowsTunnelPaths(binDirectory: options.binDirectory, dataDirectory: '${work.path}\\tunnel');
    tunnel = WindowsTunnelPlatform.withPaths(paths);
    final physical = await probe.physicalInterface();
    physicalInterface = physical.name;
    say('physical adapter: ${physical.name} ${physical.address}');
    baseline = await probe.snapshot();
    File('${work.path}\\snapshot-before.txt').writeAsStringSync(baseline.describe());

    final (preparedServer, preparedConfigs) = await TestServer.prepare(
      binDirectory: options.binDirectory,
      workDirectory: work.path,
      physicalInterface: physical.name,
      physicalAddress: physical.address,
    );
    server = preparedServer;
    configs = preparedConfigs;
    await server.start();

    final results = <ScenarioResult>[];
    try {
      for (final scenario in _scenarios) {
        if (options.only.isNotEmpty && !options.only.contains(scenario.id)) continue;
        results.add(await _runOne(scenario));
        _writeReport(results);
      }
    } finally {
      await _restoreNetwork();
      await server.stop();
      final after = await probe.snapshot();
      File('${work.path}\\snapshot-after.txt').writeAsStringSync(after.describe());
      final left = after.differencesFrom(baseline);
      say(left.isEmpty ? 'network as before the test' : 'network differs from before the test:\n${left.join('\n')}');
    }
    return results;
  }

  Future<ScenarioResult> _runOne(_Scenario scenario) async {
    final notes = <String>[];
    final started = DateTime.now();
    say('--- ${scenario.id}: ${scenario.title}');
    Outcome outcome;
    try {
      await scenario.run(notes).timeout(scenario.timeout);
      outcome = Outcome.passed;
    } on NotApplicable catch (e) {
      notes.add(e.reason);
      outcome = Outcome.notApplicable;
    } on Object catch (e) {
      notes.add('FAILED: $e');
      outcome = Outcome.failed;
      await _restoreNetwork();
    }
    final result = ScenarioResult(scenario.id, scenario.title, outcome, DateTime.now().difference(started), notes);
    say(
      '${scenario.id}: ${outcome.name} in ${result.duration.inSeconds} s${notes.isEmpty ? '' : '\n  ${notes.join('\n  ')}'}',
    );
    return result;
  }

  void _writeReport(List<ScenarioResult> results) {
    File('${options.workDirectory}\\report.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert([for (final result in results) result.toJson()]),
    );
  }

  /// Whatever a scenario left: the adapter enabled, the tunnel down, the server up.
  Future<void> _restoreNetwork() async {
    try {
      await probe.setAdapterEnabled(physicalInterface, enabled: true);
    } on Object catch (e) {
      say('enabling $physicalInterface: $e');
    }
    try {
      await tunnel.disconnect();
      await tunnel.settled;
    } on Object catch (e) {
      say('disconnect: $e');
    }
    await _until(() async => (await probe.physicalInterface()).name == physicalInterface, const Duration(seconds: 60));
  }

  // The timeouts allow for a slow computer: in the Windows on Arm virtual machine of UTM, with
  // Windows Update and Defender busy, a connect took up to 40 s.
  late final List<_Scenario> _scenarios = [
    (
      id: 'a',
      title: 'connect: adapter, default route, traffic through the server',
      run: _connect,
      timeout: const Duration(minutes: 4),
    ),
    (id: 'b', title: 'DNS resolves through the tunnel', run: _dns, timeout: const Duration(minutes: 3)),
    (id: 'c', title: 'IPv6 does not bypass the tunnel', run: _ipv6, timeout: const Duration(minutes: 3)),
    (id: 'j', title: 'status polls keep saying connected', run: _statusPolls, timeout: const Duration(minutes: 2)),
    (
      id: 'd',
      title: 'stability: a request every 5 s, no failure',
      run: _stability,
      timeout: options.hold + const Duration(minutes: 5),
    ),
    (
      id: 'e',
      title:
          'network change: ${options.networkChange == NetworkChange.route ? 'the default route is removed for 10 s' : 'the adapter is disabled and enabled'}',
      run: _networkChange,
      timeout: const Duration(minutes: 6),
    ),
    (id: 'f', title: 'server restart', run: _serverRestart, timeout: const Duration(minutes: 4)),
    (
      id: 'k',
      title: 'xray.exe crashes: the tunnel restarts it, the timer keeps its start',
      run: _coreCrash,
      timeout: const Duration(minutes: 4),
    ),
    (
      id: 'g',
      title: 'disconnect restores routes, DNS and adapters exactly',
      run: _disconnect,
      timeout: const Duration(minutes: 6),
    ),
    (
      id: 'l',
      title: 'an adapter left by an earlier run does not block connecting',
      run: _leftoverAdapter,
      timeout: const Duration(minutes: 5),
    ),
    (
      id: 'i',
      title: 'connect and disconnect ${options.cycles} times: nothing leaks',
      run: _cycles,
      timeout: Duration(minutes: 2 + 3 * options.cycles),
    ),
    (
      id: 'h',
      title: 'the app is killed: the network is not left broken',
      run: _appKilled,
      timeout: const Duration(minutes: 5),
    ),
    (
      id: 'm',
      title: 'timing: connect, disconnect to direct traffic, reconnect, ${options.timingCycles} times',
      run: _timing,
      timeout: Duration(minutes: 3 + 2 * options.timingCycles),
    ),
    (
      id: 'n',
      title: 'a second start of the app ends at once and leaves the first one running',
      run: _singleInstance,
      timeout: const Duration(minutes: 2),
    ),
  ];

  Future<void> _up() async {
    if ((await tunnel.currentStatus()).state != TunnelState.connected) {
      await tunnel.connect(configs.client());
    }
  }

  /// A request through the tunnel that the server's access log shows.
  Future<void> _requestThroughServer(String what) async {
    final mark = server.mark();
    final status = await probe.httpStatus(_probeUrl);
    check(status != null, '$what: no answer from $_probeUrl');
    final seen = await _until(
      () async => server.accessSince(mark).any((line) => line.contains(_probeTarget)),
      const Duration(seconds: 5),
    );
    check(seen, '$what: the server did not see $_probeTarget');
  }

  Future<void> _connect(List<String> notes) async {
    final started = DateTime.now();
    await tunnel.connect(configs.client());
    notes.add('connected in ${DateTime.now().difference(started).inMilliseconds} ms');
    check((await tunnel.currentStatus()).state == TunnelState.connected, 'status is not connected');
    check(await probe.adapterExists(WindowsTunnelAdapter.name), 'no adapter ${WindowsTunnelAdapter.name}');
    final via = await probe.routeInterfaceFor('203.0.113.1');
    check(via == WindowsTunnelAdapter.name, 'traffic to the internet goes through "$via"');
    await _requestThroughServer('HTTPS request');
  }

  Future<void> _dns(List<String> notes) async {
    await _up();
    final servers = await probe.dnsServersOf(WindowsTunnelAdapter.name);
    check(servers.join(',') == WindowsTunnelAdapter.dnsServers.join(','), 'adapter DNS servers: $servers');
    for (final dns in WindowsTunnelAdapter.dnsServers) {
      final via = await probe.routeInterfaceFor(dns);
      check(via == WindowsTunnelAdapter.name, 'the DNS server $dns is reached through "$via"');
    }
    final mark = server.mark();
    check(await probe.resolves('example.com'), 'example.com did not resolve');
    final queries = server.accessSince(mark).where((line) => line.contains(':53 ')).toList();
    check(queries.isNotEmpty, 'the server saw no DNS query');
    notes.add('DNS through the server: ${queries.first.trim()}');
  }

  Future<void> _ipv6(List<String> notes) async {
    await _up();
    final via = await probe.routeInterfaceFor('2001:4860:4860::8888');
    check(via == WindowsTunnelAdapter.name, 'IPv6 traffic goes through "$via"');
    if (!await probe.hasIpv6DefaultRoute()) {
      notes.add('IPv6 routes go into the tunnel');
      throw const NotApplicable('the computer has no IPv6 default route: no IPv6 traffic could bypass');
    }
    final status = await probe.httpStatus('https://[2001:4860:4860::8888]/', ipv6: true);
    notes.add('IPv6 request through the tunnel: ${status ?? 'no answer (blocked, not bypassed)'}');
  }

  Future<void> _statusPolls(List<String> notes) async {
    await _up();
    final since = (await tunnel.currentStatus()).connectedSince;
    for (var i = 0; i < 20; i++) {
      final status = await tunnel.currentStatus();
      check(status.state == TunnelState.connected && status.connectedSince == since, 'poll $i: $status');
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    notes.add('20 polls: connected since $since');
  }

  Future<void> _stability(List<String> notes) async {
    await _up();
    final end = DateTime.now().add(options.hold);
    var requests = 0;
    final failures = <String>[];
    while (DateTime.now().isBefore(end)) {
      final started = DateTime.now();
      final status = await probe.httpStatus(_probeUrl);
      requests += 1;
      if (status == null) failures.add('${started.toIso8601String()} no answer');
      final state = (await tunnel.currentStatus()).state;
      if (state != TunnelState.connected) failures.add('${started.toIso8601String()} status $state');
      await Future<void>.delayed(const Duration(seconds: 5) - DateTime.now().difference(started));
    }
    notes.add('$requests requests in ${options.hold.inMinutes} min, ${failures.length} failed');
    check(failures.isEmpty, failures.take(5).join('; '));
  }

  Future<void> _networkChange(List<String> notes) async {
    await _up();
    switch (options.networkChange) {
      case NetworkChange.route:
        final restore = await probe.defaultRouteRestoreCommand(physicalInterface);
        await probe.runLater(restore, const Duration(seconds: 60));
        try {
          await probe.removeDefaultRoute(physicalInterface);
          await Future<void>.delayed(const Duration(seconds: 10));
          final cut = await probe.httpStatus(_probeUrl, timeout: const Duration(seconds: 5));
          notes.add(
            'without the default route: ${cut == null ? 'no traffic, as expected' : 'traffic still went through ($cut)'}',
          );
        } finally {
          await probe.powershell(restore);
        }
      case NetworkChange.adapter:
        await probe.enableAdapterLater(physicalInterface, const Duration(seconds: 60));
        try {
          await probe.setAdapterEnabled(physicalInterface, enabled: false);
          await Future<void>.delayed(const Duration(seconds: 5));
        } finally {
          await probe.setAdapterEnabled(physicalInterface, enabled: true);
        }
    }
    final back = DateTime.now();
    // The tunnel may start Xray afresh when the network is back: status "connecting" for a few
    // seconds, then connected with traffic.
    final recovered = await _until(
      () async =>
          (await tunnel.currentStatus()).state == TunnelState.connected &&
          await probe.httpStatus(_probeUrl, timeout: const Duration(seconds: 5)) != null,
      const Duration(seconds: 90),
    );
    check(recovered, 'not connected with traffic 90 s after the network came back');
    notes.add('connected with traffic ${DateTime.now().difference(back).inSeconds} s after the network came back');
    check(
      await probe.routeInterfaceFor('203.0.113.1') == WindowsTunnelAdapter.name,
      'the tunnel no longer has the routes',
    );
    await _requestThroughServer('after the network change');
  }

  Future<void> _serverRestart(List<String> notes) async {
    await _up();
    await server.stop();
    await Future<void>.delayed(const Duration(seconds: 3));
    await server.start();
    final back = DateTime.now();
    final recovered = await _until(
      () async => await probe.httpStatus(_probeUrl, timeout: const Duration(seconds: 5)) != null,
      const Duration(seconds: 60),
    );
    check(recovered, 'no traffic 60 s after the server came back');
    notes.add('traffic again ${DateTime.now().difference(back).inSeconds} s after the server came back');
    await _requestThroughServer('after the server restart');
  }

  Future<void> _coreCrash(List<String> notes) async {
    await _up();
    final since = (await tunnel.currentStatus()).connectedSince;
    await probe.powershell(
      "Get-Process -Name xray | Where-Object { \$_.Path -eq '${paths.xrayExecutable}' } | Stop-Process -Force",
    );
    final killed = DateTime.now();
    final recovered = await _until(() async {
      final status = await tunnel.currentStatus();
      return status.state == TunnelState.connected &&
          await probe.httpStatus(_probeUrl, timeout: const Duration(seconds: 5)) != null;
    }, const Duration(seconds: 60));
    check(recovered, 'the tunnel did not come back within 60 s');
    notes.add('up again ${DateTime.now().difference(killed).inSeconds} s after xray.exe was killed');
    final after = (await tunnel.currentStatus()).connectedSince;
    check(after == since, 'the connection time moved from $since to $after');
  }

  Future<void> _disconnect(List<String> notes) async {
    if ((await tunnel.currentStatus()).state == TunnelState.connected) await tunnel.disconnect();
    await tunnel.settled;
    final before = await probe.snapshot();
    await tunnel.connect(configs.client());
    await tunnel.disconnect();
    await tunnel.settled;
    check((await tunnel.currentStatus()).state == TunnelState.disconnected, 'status is not disconnected');
    check(!await probe.adapterExists(WindowsTunnelAdapter.name), 'the adapter is still there');
    final differences = (await probe.snapshot()).differencesFrom(before);
    check(differences.isEmpty, 'the network changed:\n${differences.join('\n')}');
    check(await probe.httpStatus(_probeUrl) != null, 'no traffic without the tunnel');
    notes.add('routes, DNS servers and adapters as before');
  }

  Future<void> _leftoverAdapter(List<String> notes) async {
    if ((await tunnel.currentStatus()).state == TunnelState.connected) await tunnel.disconnect();
    await tunnel.settled;
    // An xray.exe with the tunnel's adapter and no app: what a crash without the job object
    // leaves.
    final orphanConfig = File('${options.workDirectory}\\orphan.json')
      ..writeAsStringSync(
        jsonEncode({
          'inbounds': [
            {
              'protocol': 'tun',
              'port': 0,
              'settings': {'name': WindowsTunnelAdapter.name, 'MTU': 1500},
            },
          ],
          'outbounds': [
            {'protocol': 'blackhole'},
          ],
        }),
      );
    final orphan = await Process.start(
      paths.xrayExecutable,
      ['run', '-c', orphanConfig.path],
      workingDirectory: paths.binDirectory,
      mode: ProcessStartMode.detached,
    );
    final appeared = await _until(() => probe.adapterExists(WindowsTunnelAdapter.name), const Duration(seconds: 15));
    check(appeared, 'the leftover adapter did not appear');
    notes.add('leftover xray.exe pid ${orphan.pid} with the adapter');
    await tunnel.connect(configs.client());
    await _requestThroughServer('after taking over from the leftover');
    check(await probe.processCount(paths.xrayExecutable) == 1, 'more than one xray.exe of the tunnel runs');
    await tunnel.disconnect();
    await tunnel.settled;
  }

  Future<void> _cycles(List<String> notes) async {
    if ((await tunnel.currentStatus()).state == TunnelState.connected) await tunnel.disconnect();
    await tunnel.settled;
    final before = await probe.snapshot();
    final handlesBefore = await probe.handleCount(pid);
    final times = <int>[];
    for (var i = 1; i <= options.cycles; i++) {
      final started = DateTime.now();
      await tunnel.connect(configs.client());
      check(await probe.httpStatus(_probeUrl) != null, 'cycle $i: no traffic');
      await tunnel.disconnect();
      await tunnel.settled;
      times.add(DateTime.now().difference(started).inMilliseconds);
      check(!await probe.adapterExists(WindowsTunnelAdapter.name), 'cycle $i: the adapter is still there');
      check(await probe.processCount(paths.xrayExecutable) == 0, 'cycle $i: xray.exe still runs');
    }
    final handlesAfter = await probe.handleCount(pid);
    final differences = (await probe.snapshot()).differencesFrom(before);
    check(differences.isEmpty, 'the network changed:\n${differences.join('\n')}');
    notes.add('${options.cycles} cycles, ${times.reduce((a, b) => a + b) ~/ times.length} ms each on average');
    notes.add('handles of the test process: $handlesBefore before, $handlesAfter after');
    check(handlesAfter - handlesBefore < 300, 'the test process gained ${handlesAfter - handlesBefore} handles');
  }

  Future<void> _appKilled(List<String> notes) async {
    final app = options.appExecutable;
    if (app == null) throw const NotApplicable('no test build of the app given (--app)');
    if ((await tunnel.currentStatus()).state == TunnelState.connected) await tunnel.disconnect();
    await tunnel.settled;
    final appXray = '${File(app).parent.path}\\xray.exe';
    final before = await probe.snapshot();
    final configFile = File('${options.workDirectory}\\app-config.json')
      ..writeAsStringSync(jsonEncode(configs.client().toJson()));
    final ready = File('${options.workDirectory}\\app-ready.txt');
    if (ready.existsSync()) ready.deleteSync();
    final process = await Process.start(app, [
      '--tunnel-test-hold',
      '--config=${configFile.path}',
      '--ready=${ready.path}',
    ], mode: ProcessStartMode.detached);
    final up = await _until(
      () async => ready.existsSync() && ready.readAsStringSync().isNotEmpty,
      const Duration(seconds: 60),
    );
    check(up, 'the app did not report within 60 s');
    final state = ready.readAsStringSync().trim();
    check(state == 'connected', 'the app reported: $state');
    await _requestThroughServer('through the tunnel of the app');
    await probe.powershell('Stop-Process -Id ${process.pid} -Force');
    final killed = DateTime.now();
    final cleaned = await _until(
      () async => !await probe.adapterExists(WindowsTunnelAdapter.name) && await probe.processCount(appXray) == 0,
      const Duration(seconds: 30),
    );
    // Windows removes the adapter of a process that ended without closing it within about 15 s
    // in the virtual machine of the test (6 to 15 s observed).
    check(cleaned, 'xray.exe or the adapter outlived the app by 30 s');
    notes.add(
      'xray.exe and the adapter gone ${DateTime.now().difference(killed).inMilliseconds} ms after the app was killed',
    );
    final differences = (await probe.snapshot()).differencesFrom(before);
    check(differences.isEmpty, 'the network changed:\n${differences.join('\n')}');
    check(await probe.httpStatus(_probeUrl) != null, 'no traffic after the app was killed');
  }

  Future<void> _singleInstance(List<String> notes) async {
    final app = options.appExecutable;
    if (app == null) throw const NotApplicable('no test build of the app given (--app)');
    check(await probe.processCount(app) == 0, 'the test build of the app is already running');
    final first = await Process.start(app, ['--tunnel-test-idle'], mode: ProcessStartMode.detached);
    try {
      final started = await _until(() async => await probe.processCount(app) == 1, const Duration(seconds: 30));
      check(started, 'the first app did not start');
      // Its window, which the second start brings to the front, comes a moment after its mutex.
      await Future<void>.delayed(const Duration(seconds: 5));
      final clock = Stopwatch()..start();
      final second = await Process.start(app, ['--tunnel-test-idle']);
      final code = await second.exitCode.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          second.kill();
          return -1;
        },
      );
      check(code == 0, 'the second start ended with $code (-1: still running after 10 s)');
      notes.add('the second start ended with 0 after ${clock.elapsedMilliseconds} ms');
      check(await probe.processCount(app) == 1, 'not exactly one app runs after the second start');
    } finally {
      await probe.powershell('Stop-Process -Id ${first.pid} -Force -ErrorAction SilentlyContinue');
    }
  }

  /// Budgets for the Windows on Arm virtual machine of UTM (x64 under emulation, so generous);
  /// a real x64 computer should be well inside them.
  static const _connectMedianBudget = Duration(seconds: 12);
  static const _directMedianBudget = Duration(seconds: 3);

  Future<void> _timing(List<String> notes) async {
    if ((await tunnel.currentStatus()).state == TunnelState.connected) await tunnel.disconnect();
    await tunnel.settled;
    final connects = <int>[];
    final firstBytes = <int>[];
    final disconnects = <int>[];
    final directs = <int>[];
    final reconnects = <int>[];
    for (var i = 0; i < options.timingCycles; i++) {
      var clock = Stopwatch()..start();
      await tunnel.connect(configs.client());
      connects.add(clock.elapsedMilliseconds);
      final traffic = await _until(
        () async => await probe.httpStatus(_probeUrl, timeout: const Duration(seconds: 5)) != null,
        const Duration(seconds: 30),
      );
      check(traffic, 'round $i: no traffic 30 s after connect returned');
      firstBytes.add(clock.elapsedMilliseconds);

      clock = Stopwatch()..start();
      int? returned;
      final stopping = tunnel.disconnect().then((_) => returned = clock.elapsedMilliseconds);
      // Direct traffic: no route to the internet through the tunnel adapter (route print, cheap
      // enough to poll) and a request that gets an answer.
      final direct = await _until(() async =>
          !(await probe.routesThroughTunnel()) &&
          await probe.httpStatus(_probeUrl, timeout: const Duration(seconds: 5)) != null,
          const Duration(seconds: 60), interval: const Duration(milliseconds: 100));
      check(direct, 'round $i: no direct traffic 60 s after disconnect');
      directs.add(clock.elapsedMilliseconds);
      await stopping;
      disconnects.add(returned!);
      // No wait for [tunnel.settled]: the reconnect below has to cope with a tunnel that is
      // still being taken down.

      clock = Stopwatch()..start();
      await tunnel.connect(configs.client());
      reconnects.add(clock.elapsedMilliseconds);
      await tunnel.disconnect();
      await tunnel.settled;
    }
    String stats(String name, List<int> values) {
      final sorted = [...values]..sort();
      return '$name median ${sorted[sorted.length ~/ 2]} ms, worst ${sorted.last} ms';
    }

    int median(List<int> values) => ([...values]..sort())[values.length ~/ 2];
    notes
      ..add(stats('connect returned', connects))
      ..add(stats('first answer through the tunnel', firstBytes))
      ..add(stats('disconnect to direct traffic', directs))
      ..add(stats('disconnect returned', disconnects))
      ..add(stats('reconnect right after disconnect', reconnects));
    check(
      median(connects) <= _connectMedianBudget.inMilliseconds,
      'connect median ${median(connects)} ms over the budget of ${_connectMedianBudget.inSeconds} s',
    );
    check(
      median(directs) <= _directMedianBudget.inMilliseconds,
      'disconnect-to-direct median ${median(directs)} ms over the budget of ${_directMedianBudget.inSeconds} s',
    );
    check(
      median(reconnects) <= median(connects) * 1.5 + 1000,
      'reconnect median ${median(reconnects)} ms slower than a first connect (${median(connects)} ms)',
    );
  }

  static Future<bool> _until(
    Future<bool> Function() condition,
    Duration timeout, {
    Duration interval = const Duration(seconds: 1),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      try {
        if (await condition()) return true;
      } on ProbeException {
        // The network may be changing; try again.
      }
      await Future<void>.delayed(interval);
    }
    return false;
  }
}
