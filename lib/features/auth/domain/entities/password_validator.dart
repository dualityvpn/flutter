import 'dart:convert';

import 'package:duality/generated/l10n.dart';

abstract class PasswordValidator {
  static const int minLength = 8;
  static const int maxBytes = 72;

  static String? validatePassword(String? password) {
    if (password?.isEmpty ?? true) {
      return S.current.fieldsErrorsPasswordIsEmpty;
    }
    if (password!.runes.length < minLength) {
      return S.current.fieldsErrorsPasswordTooLowPrivacy;
    }
    if (utf8.encode(password).length > maxBytes) {
      return S.current.fieldsErrorsPasswordTooLong;
    }
    return null;
  }
}
