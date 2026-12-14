class ConnectionValidationException implements Exception {
  final String message;

  ConnectionValidationException(this.message);

  @override
  String toString() => 'ConnectionValidationException: $message';
}

class ConnectionTimeoutException implements Exception {
  final String message;
  final Duration timeout;

  ConnectionTimeoutException(this.message, this.timeout);

  @override
  String toString() =>
      'ConnectionTimeoutException: $message (${timeout.inSeconds}s)';
}

class AppBackgroundException implements Exception {
  final String message;

  AppBackgroundException(this.message);

  @override
  String toString() => 'AppBackgroundException: $message';
}
