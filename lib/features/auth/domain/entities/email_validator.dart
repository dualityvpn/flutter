import 'package:duality/generated/l10n.dart';

abstract class EmailValidator {
  static const String _emailPattern =
      r'^(([^<>()[\]\\.,;:\s@\"]+(\.[^<>()[\]\\.,;:\s@\"]+)*)|(\".+\"))@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\])|(([a-zA-Z\-0-9]+\.)+[a-zA-Z]{2,}))$';

  static String? validateEmail(String? email) {
    final trimmedEmail = email?.trim();
    if (trimmedEmail?.isEmpty ?? true) {
      return S.current.fieldsErrorsEmailIsEmpty;
    }
    if (!trimmedEmail!.contains('@')) {
      return S.current.fieldsErrorsEmailRegexFailed;
    }
    var regExp = RegExp(_emailPattern);
    if (!regExp.hasMatch(trimmedEmail)) {
      return S.current.fieldsErrorsEmailRegexFailed;
    }
    return null;
  }

  static String? validateEmailIsEntered(String? email) {
    if (email?.trim().isEmpty ?? true) {
      return S.current.fieldsErrorsEmailIsEmpty;
    }
    return null;
  }
}
