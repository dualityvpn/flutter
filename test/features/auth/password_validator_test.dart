import 'package:duality/features/auth/domain/entities/password_validator.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    await S.load(const Locale('en'));
  });

  group('PasswordValidator', () {
    test('rejects an empty password', () {
      expect(PasswordValidator.validatePassword(''), S.current.fieldsErrorsPasswordIsEmpty);
      expect(PasswordValidator.validatePassword(null), S.current.fieldsErrorsPasswordIsEmpty);
    });

    test('rejects a password shorter than 8 characters', () {
      expect(PasswordValidator.validatePassword('abc1234'), S.current.fieldsErrorsPasswordTooLowPrivacy);
    });

    test('accepts 8 characters without digits or special characters', () {
      expect(PasswordValidator.validatePassword('abcdefgh'), isNull);
    });

    test('accepts spaces and does not trim them', () {
      expect(PasswordValidator.validatePassword('  abcdef'), isNull);
    });

    test('accepts exactly 72 bytes', () {
      expect(PasswordValidator.validatePassword('a' * 72), isNull);
    });

    test('rejects more than 72 bytes', () {
      expect(PasswordValidator.validatePassword('a' * 73), S.current.fieldsErrorsPasswordTooLong);
    });

    test('counts multi-byte characters in UTF-8 bytes', () {
      expect(PasswordValidator.validatePassword('я' * 36), isNull);
      expect(PasswordValidator.validatePassword('я' * 37), S.current.fieldsErrorsPasswordTooLong);
    });
  });
}
