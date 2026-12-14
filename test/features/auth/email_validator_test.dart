import 'package:duality/features/auth/domain/entities/email_validator.dart';
import 'package:duality/generated/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    await S.load(const Locale('en'));
  });

  group('EmailValidator.validateEmailIsEntered', () {
    test('rejects an empty email', () {
      expect(EmailValidator.validateEmailIsEntered(''), S.current.fieldsErrorsEmailIsEmpty);
      expect(EmailValidator.validateEmailIsEntered(null), S.current.fieldsErrorsEmailIsEmpty);
      expect(EmailValidator.validateEmailIsEntered('   '), S.current.fieldsErrorsEmailIsEmpty);
    });

    test('does not check the format', () {
      expect(EmailValidator.validateEmailIsEntered('not-an-email'), isNull);
    });
  });

  group('EmailValidator.validateEmail', () {
    test('still checks the format for sign-up', () {
      expect(EmailValidator.validateEmail('not-an-email'), isNotNull);
      expect(EmailValidator.validateEmail('user@example.com'), isNull);
    });

    test('ignores surrounding spaces', () {
      expect(EmailValidator.validateEmail(' user@example.com '), isNull);
    });
  });
}
