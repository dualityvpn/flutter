/// Sends errors to the crash reporting service of the platform.
abstract interface class CrashReporter {
  Future<void> record(Object error, StackTrace? stackTrace);
}
