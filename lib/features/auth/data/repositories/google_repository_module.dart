import 'dart:io';

import 'package:duality/core/exceptions/exception_to_failure_converter.dart';
import 'package:duality/core/services/logger/logger_service.dart';
import 'package:duality/features/auth/data/repositories/unsupported_google_repository.dart';
import 'package:duality/features/auth/domain/repositories/google_repository.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:injectable/injectable.dart';

/// The one place that picks Google sign-in for the platform the app runs on.
@module
abstract class GoogleRepositoryModule {
  @lazySingleton
  GoogleRepository googleRepository(
    GoogleSignIn googleSignIn,
    LoggerService loggerService,
    ExceptionToFailureConverter converter,
  ) => Platform.isWindows
      ? const UnsupportedGoogleRepository()
      : GoogleRepositoryImpl(googleSignIn, loggerService, converter);
}
