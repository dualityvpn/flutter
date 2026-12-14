import 'package:duality/core/errors/failure.dart';
import 'package:duality/core/exceptions/base_app_exception.dart';
import 'package:duality/generated/l10n.dart';

class EmptySecureStorageValue extends BaseAppException {
  @override
  Failure toFailure() => MessageFailure(S.current.errorsEmptySecureStorage);
}
