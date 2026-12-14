import 'package:duality/core/errors/failure.dart';

abstract class BaseAppException implements Exception {
  BaseAppException();

  Failure toFailure();
}
