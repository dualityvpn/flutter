import 'dart:io';

/// Where the logger also writes its lines, besides the debug console: a file on Windows, so
/// that a tester can send what happened (README, "Windows"). Nothing on Android, which has
/// Crashlytics.
abstract interface class AppLogSink {
  void write(String level, String message);
}

final class NoAppLogSink implements AppLogSink {
  const NoAppLogSink();

  @override
  void write(String level, String message) {}
}

/// Appends redacted lines to a file; the file starts anew (the old one kept as `.1`) when it
/// passes [maxBytes].
final class FileAppLogSink implements AppLogSink {
  final File _file;
  final int maxBytes;

  FileAppLogSink(String path, {this.maxBytes = 2 * 1024 * 1024}) : _file = File(path);

  @override
  void write(String level, String message) {
    try {
      _file.parent.createSync(recursive: true);
      if (_file.existsSync() && _file.lengthSync() > maxBytes) {
        _file.renameSync('${_file.path}.1');
      }
      final line = '${DateTime.now().toUtc().toIso8601String()} $level ${redactForLog(message)}\n';
      _file.writeAsStringSync(line, mode: FileMode.append, flush: true);
    } on FileSystemException {
      // A log that cannot be written must not break the app.
    }
  }
}

final _jwt = RegExp(r'eyJ[\w-]+\.[\w-]+\.[\w-]+');
final _bearer = RegExp(r'Bearer\s+\S+', caseSensitive: false);
final _email = RegExp(r'[\w.%+-]+@[\w-]+(\.[\w-]+)+');
final _secretField = RegExp(
  r'''(password|passwd|token|secret|api[_-]?key|authorization|refresh)(["']?\s*[:=]\s*["']?)[^\s"',}&]+''',
  caseSensitive: false,
);
final _urlQueryOrUser = RegExp(r'(https?://)([^/\s@]+@)?([^\s?#]+)(\?[^\s#]*)?');

/// The message without what must not be written to a file: tokens (JWT, bearer), e-mail
/// addresses, values of password/token/key fields, the user part and the query of URLs.
String redactForLog(String message) => message
    .replaceAll(_jwt, '<token>')
    .replaceAll(_bearer, 'Bearer <token>')
    .replaceAllMapped(_urlQueryOrUser, (m) => '${m[1]}${m[3]}${m[4] == null ? '' : '?<query>'}')
    .replaceAll(_email, '<email>')
    .replaceAllMapped(_secretField, (m) => '${m[1]}${m[2]}<redacted>');
