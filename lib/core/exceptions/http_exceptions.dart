abstract interface class HttpException implements Exception {
  final String? message;

  HttpException({
    this.message,
  });
}

final class ConnectionErrorException extends HttpException {
  ConnectionErrorException({super.message});
}

class BadResponseFormatException extends HttpException {
  BadResponseFormatException({super.message});
}

class UnauthorizedHttpException extends HttpException {
  UnauthorizedHttpException({super.message});
}

class UncaughtHttpException extends HttpException {
  final StackTrace stackTrace;

  UncaughtHttpException({
    super.message,
    required this.stackTrace,
  });
}

/// HTTP 429: the backend's rate limit refused the request.
class TooManyRequestsHttpException extends HttpException {
  TooManyRequestsHttpException({super.message});
}

/// An HTTP error answer without the backend's error body.
class HttpMethodException extends HttpException {
  final int? statusCode;

  HttpMethodException({super.message, this.statusCode});
}
