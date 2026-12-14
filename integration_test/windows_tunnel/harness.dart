import 'dart:io';

import 'scenarios.dart';

/// The Windows tunnel test, run by `integration_test/windows_tunnel/run.ps1` (README, "Windows"):
///
///     dart run integration_test/windows_tunnel/harness.dart --bin=windows\tunnel --work=C:\duality-tunnel-test
///         [--app=build\windows\x64\runner\Debug\duality.exe] [--hold-minutes=10] [--cycles=20]
///         [--only=a,b,g] [--network-change=route|adapter]
///
/// It needs administrator rights (the adapter, routes and DNS servers) and changes the network
/// of the computer while it runs; it restores it at the end. Exit code 0 when no scenario
/// failed. The report is report.json in the work folder.
Future<void> main(List<String> arguments) async {
  final args = {
    for (final argument in arguments)
      if (argument.startsWith('--') && argument.contains('='))
        argument.substring(2, argument.indexOf('=')): argument.substring(argument.indexOf('=') + 1),
  };
  final bin = args['bin'];
  final work = args['work'];
  if (bin == null || work == null) {
    stderr.writeln('usage: harness.dart --bin=<folder of xray.exe> --work=<folder> [--app=<test build>] '
        '[--hold-minutes=10] [--cycles=20] [--only=a,b]');
    exit(64);
  }
  final options = TestOptions(
    binDirectory: Directory(bin).absolute.path,
    workDirectory: Directory(work).absolute.path,
    appExecutable: args['app'] == null ? null : File(args['app']!).absolute.path,
    hold: Duration(minutes: int.parse(args['hold-minutes'] ?? '10')),
    cycles: int.parse(args['cycles'] ?? '20'),
    only: {...?args['only']?.split(',').where((id) => id.isNotEmpty)},
    networkChange: NetworkChange.values.byName(args['network-change'] ?? 'route'),
    timingCycles: int.parse(args['timing-cycles'] ?? '10'),
  );
  final log = File('${options.workDirectory}\\harness.log');
  Directory(options.workDirectory).createSync(recursive: true);
  void say(String line) {
    final stamped = '${DateTime.now().toIso8601String()} $line';
    stdout.writeln(stamped);
    log.writeAsStringSync('$stamped\n', mode: FileMode.append);
  }

  final results = await TunnelScenarios(options, say: say).run();
  final failed = results.where((result) => result.outcome == Outcome.failed).toList();
  say('summary: ${results.map((result) => '${result.id}=${result.outcome.name}').join(' ')}');
  exit(failed.isEmpty ? 0 : 1);
}
