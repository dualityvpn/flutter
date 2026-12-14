import 'package:duality/core/services/crash_reporting/crash_reporter.dart';
import 'package:duality/core/services/crash_reporting/no_crash_reporter.dart';
import 'package:duality/core/services/logger/app_log_sink.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:flutter_test/flutter_test.dart';

final class _RecordingReporter implements CrashReporter {
  final List<Object> recorded = [];

  @override
  Future<void> record(Object error, StackTrace? stackTrace) async => recorded.add(error);
}

void main() {
  test('the logger hands every handled error to the crash reporter of the platform', () async {
    final reporter = _RecordingReporter();
    final error = StateError('boom');
    LoggerService(reporter, const NoAppLogSink()).handle(error, stackTrace: StackTrace.current);
    await pumpEventQueue();
    expect(reporter.recorded, [error]);
  });

  test('without crash reporting (Windows) handling an error completes and reports nothing', () async {
    await expectLater(const NoCrashReporter().record(StateError('boom'), null), completes);
  });
}
