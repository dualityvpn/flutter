import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:duality/core/services/vpn/windows/windows_tunnel_paths.dart';

/// A running xray.exe.
abstract interface class XrayRun {
  int get pid;

  /// Completes when the process has ended.
  Future<int> get exitCode;

  /// Ends the process at once (TerminateProcess). Wintun then removes the adapter.
  void kill();
}

/// Starts xray.exe with a configuration file.
abstract interface class XrayLauncher {
  Future<XrayRun> start(String configPath);
}

final class IoXrayLauncher implements XrayLauncher {
  final WindowsTunnelPaths _paths;

  const IoXrayLauncher(this._paths);

  @override
  Future<XrayRun> start(String configPath) async {
    final process = await Process.start(
      _paths.xrayExecutable,
      ['run', '-c', configPath],
      workingDirectory: _paths.binDirectory,
      // Where Xray-core reads geoip.dat and geosite.dat.
      environment: {'XRAY_LOCATION_ASSET': _paths.binDirectory},
    );
    final log = File(_paths.xrayLog);
    log.parent.createSync(recursive: true);
    final sink = log.openWrite(mode: FileMode.append);
    sink.writeln('--- ${DateTime.now().toUtc().toIso8601String()} xray.exe pid ${process.pid}');
    final output = _merge([
      process.stdout.transform(utf8.decoder),
      process.stderr.transform(utf8.decoder),
    ]);
    final copied = output.forEach(sink.write).whenComplete(sink.close);
    return _IoXrayRun(process, copied);
  }
}

final class _IoXrayRun implements XrayRun {
  final Process _process;
  final Future<void> _outputCopied;

  _IoXrayRun(this._process, this._outputCopied);

  @override
  int get pid => _process.pid;

  @override
  Future<int> get exitCode async {
    final code = await _process.exitCode;
    await _outputCopied;
    return code;
  }

  @override
  void kill() => _process.kill(ProcessSignal.sigkill);
}

/// The items of [streams] in the order they arrive (stdout and stderr of the process).
Stream<T> _merge<T>(List<Stream<T>> streams) {
  final controller = StreamController<T>();
  var open = streams.length;
  for (final stream in streams) {
    stream.listen(
      controller.add,
      onError: controller.addError,
      onDone: () {
        open -= 1;
        if (open == 0) controller.close();
      },
    );
  }
  return controller.stream;
}
