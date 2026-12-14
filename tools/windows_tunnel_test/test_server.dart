import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'test_configs.dart';

/// The local Xray server of the test: a copy of xray.exe in the work folder (so that the
/// tunnel's cleanup, which stops xray.exe by its path, never takes it for its own), a
/// self-signed certificate made by `xray tls cert`, and an access log that shows what went
/// through the server.
final class TestServer {
  final String workDirectory;
  final String physicalInterface;
  final int port;
  final String password;
  Process? _process;

  TestServer._(this.workDirectory, this.physicalInterface, this.port, this.password);

  String get executable => '$workDirectory\\server\\xray.exe';
  String get accessLog => '$workDirectory\\server\\access.log';
  String get errorLog => '$workDirectory\\server\\server.log';
  String get _config => '$workDirectory\\server\\server.json';

  /// Prepares the server from the xray.exe in [binDirectory] and returns it with the
  /// configurations of server and client. The server is not started yet.
  static Future<(TestServer, TunnelTestConfigs)> prepare({
    required String binDirectory,
    required String workDirectory,
    required String physicalInterface,
    required String physicalAddress,
  }) async {
    final folder = Directory('$workDirectory\\server')..createSync(recursive: true);
    for (final file in ['xray.exe', 'geoip.dat', 'geosite.dat']) {
      File('$binDirectory\\$file').copySync('${folder.path}\\$file');
    }
    final random = Random.secure();
    final password = List.generate(24, (_) => random.nextInt(16).toRadixString(16)).join();
    final port = 20000 + random.nextInt(20000);
    final server = TestServer._(workDirectory, physicalInterface, port, password);

    final cert = await Process.run(server.executable, [
      'tls', 'cert', '-domain=${TunnelTestConfigs.serverName}', '-file=${folder.path}\\cert',
    ]);
    if (cert.exitCode != 0) throw StateError('xray tls cert failed: ${cert.stdout}${cert.stderr}');
    final hash = await Process.run(server.executable, ['tls', 'hash', '--cert', '${folder.path}\\cert.crt']);
    final sha256 = RegExp(r'[0-9a-f]{64}').firstMatch('${hash.stdout}')?.group(0);
    if (sha256 == null) throw StateError('xray tls hash failed: ${hash.stdout}${hash.stderr}');

    File(server._config).writeAsStringSync(jsonEncode(TunnelTestConfigs.server(
      port: port,
      password: password,
      certificateFile: '${folder.path}\\cert.crt',
      keyFile: '${folder.path}\\cert.key',
      accessLog: server.accessLog,
      physicalInterface: physicalInterface,
    )));
    return (
      server,
      TunnelTestConfigs(
        serverAddress: physicalAddress,
        serverPort: port,
        password: password,
        certificateSha256: sha256,
      ),
    );
  }

  Future<void> start() async {
    final process = await Process.start(executable, ['run', '-c', _config],
        workingDirectory: '$workDirectory\\server');
    final log = File(errorLog).openWrite(mode: FileMode.append);
    process.stdout.listen(log.add);
    process.stderr.listen(log.add);
    _process = process;
    await Future<void>.delayed(const Duration(seconds: 2));
  }

  Future<void> stop() async {
    final process = _process;
    _process = null;
    if (process == null) return;
    process.kill(ProcessSignal.sigkill);
    await process.exitCode.timeout(const Duration(seconds: 5), onTimeout: () => -1);
  }

  /// The length of the access log now, to read what comes after.
  int mark() => File(accessLog).existsSync() ? File(accessLog).lengthSync() : 0;

  /// The access log lines written after [mark].
  List<String> accessSince(int mark) {
    final file = File(accessLog);
    if (!file.existsSync()) return const [];
    final bytes = file.readAsBytesSync();
    if (bytes.length <= mark) return const [];
    return const LineSplitter().convert(utf8.decode(bytes.sublist(mark), allowMalformed: true));
  }
}
