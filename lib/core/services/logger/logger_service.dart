import 'package:duality/core/services/crash_reporting/crash_reporter.dart';
import 'package:duality/core/services/logger/app_log_sink.dart';
import 'package:injectable/injectable.dart';
import 'package:talker_flutter/talker_flutter.dart';

@singleton
class LoggerService {
  final CrashReporter _crashReporter;
  final AppLogSink _sink;

  LoggerService(this._crashReporter, this._sink);

  late final Talker _logger = TalkerFlutter.init(
    settings: TalkerSettings(
      timeFormat: TimeFormat.yearMonthDayAndTime,
    ),
  );

  void handle(
    Object e, {
    StackTrace? stackTrace,
    dynamic msg,
  }) async {
    _logger.handle(e, stackTrace, msg);
    _sink.write('ERROR', '${msg ?? ''} $e${stackTrace == null ? '' : '\n$stackTrace'}');
    await _crashReporter.record(e, stackTrace);
  }

  void log(
    dynamic message, {
    Object? exception,
    StackTrace? stackTrace,
  }) {
    _logger.log(
      message,
      exception: exception,
      stackTrace: stackTrace,
    );
    _sink.write('INFO', exception == null ? '$message' : '$message $exception');
  }
}
