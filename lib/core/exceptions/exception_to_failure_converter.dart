import 'package:dio/dio.dart';
import 'package:duality/core/constants/api_error_codes.dart';
import 'package:duality/core/enums/code_refusal.dart';
import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/exceptions/api_exception.dart';
import 'package:duality/core/exceptions/base_app_exception.dart';
import 'package:duality/core/exceptions/http_exceptions.dart';
import 'package:duality/core/exceptions/secure_storage_exception.dart';
import 'package:duality/core/services/crash_reporting/crash_reporter.dart';
import 'package:injectable/injectable.dart';
import 'package:talker_flutter/talker_flutter.dart';

@singleton
final class ExceptionToFailureConverter {
  final Talker _talker;
  final CrashReporter _crashReporter;
  const ExceptionToFailureConverter(
    this._talker,
    this._crashReporter,
  );

  void _log(
    Object exception,
    StackTrace s,
  ) {
    if (exception is DioException ||
        exception is HttpMethodException ||
        exception is ApiException ||
        exception is UnauthorizedHttpException ||
        exception is ConnectionErrorException ||
        exception is TooManyRequestsHttpException ||
        exception is EmptySecureStorageValue) {
      _talker.warning(exception, s);
      return;
    }
    _talker.handle(exception, s);
    _crashReporter.record(exception, s);
  }

  Failure _convertExceptionToFailureSync(
    Object exception,
    StackTrace s,
  ) => switch (exception) {
    ConnectionErrorException() => const NoInternetFailure(),
    UnauthorizedHttpException() => UnauthorizedServerFailure(),
    TooManyRequestsHttpException() => const TooManyAttemptsFailure(),
    DioException() => MessageFailure(exception.message),
    HttpMethodException() => MessageFailure(exception.message),
    ApiException() => _convertApiException(exception),
    UnknownApiException() => MessageFailure(exception.message),
    BaseAppException() => exception.toFailure(),
    Failure() => exception,
    (_) => UnknownFailure(
      error: exception,
      stackTrace: s,
    ),
  };

  Failure _convertApiException(ApiException exception) {
    // Check for specific error codes
    switch (exception.code) {
      case ApiErrorCodes.policyNotAccepted:
        return const PolicyNotAcceptedFailure();
      default:
        final CodeRefusal? refusal = CodeRefusal.fromApiCode(exception.code);
        return refusal != null
            ? CodeRefusedFailure(refusal)
            : MessageFailure(exception.message);
    }
  }

  Failure convert(
    Object exception,
    StackTrace stackTrace,
  ) {
    _log(exception, stackTrace);
    return _convertExceptionToFailureSync(
      exception,
      stackTrace,
    );
  }
}
