import 'package:duality/core/services/crash_reporting/crash_reporter.dart';

/// No crash reporting: Firebase Crashlytics has no Windows SDK. Calling it there fails with
/// MissingPluginException, and the logger, which reports every unhandled error, then reports
/// that failure too, without end.
final class NoCrashReporter implements CrashReporter {
  const NoCrashReporter();

  @override
  Future<void> record(Object error, StackTrace? stackTrace) async {}
}
