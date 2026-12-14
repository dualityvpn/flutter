import 'dart:developer' as developer;
import 'dart:io';

/// The log of the Windows tunnel: one line per event, in `%LOCALAPPDATA%\Duality VPN\logs`,
/// so that a tester can send it (README, "Windows"). The file is started anew when it grows
/// past [maxBytes].
final class TunnelLog {
  final File _file;
  final int maxBytes;

  TunnelLog(String path, {this.maxBytes = 2 * 1024 * 1024}) : _file = File(path);

  void write(String message) {
    final line = '${DateTime.now().toUtc().toIso8601String()} $message';
    developer.log(message, name: 'WindowsTunnel');
    try {
      _file.parent.createSync(recursive: true);
      if (_file.existsSync() && _file.lengthSync() > maxBytes) {
        _file.renameSync('${_file.path}.1');
      }
      _file.writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
    } on FileSystemException catch (e) {
      developer.log('cannot write ${_file.path}: ${e.message}', name: 'WindowsTunnel');
    }
  }
}
