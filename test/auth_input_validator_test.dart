import 'package:flutter_test/flutter_test.dart';
import '../lib/presentation/viewmodels/auth_input_validator.dart';

void main() {
  group('AuthInputValidator email', () {
    test('accepts normal and trimmed emails', () {
      expect(AuthInputValidator.isValidEmail('person@example.com'), isTrue);
      expect(AuthInputValidator.isValidEmail(' person@example.com '), isTrue);
    });
    test('rejects malformed emails and whitespace', () {
      for (final email in ['', 'plain-text', 'a@', '@b.com', 'a b@c.com', 'a@b', 'a@b..com']) {
        expect(AuthInputValidator.isValidEmail(email), isFalse, reason: email);
      }
    });
  });

  group('AuthInputValidator full name', () {
    test('accepts names within bounds', () {
      expect(AuthInputValidator.isValidFullName('Ali'), isTrue);
      expect(AuthInputValidator.isValidFullName('  Noor  '), isTrue);
    });
    test('rejects short and long names', () {
      expect(AuthInputValidator.isValidFullName('A'), isFalse);
      expect(AuthInputValidator.isValidFullName(' '), isFalse);
      expect(AuthInputValidator.isValidFullName('x' * 51), isFalse);
    });
  });

  group('AuthInputValidator signup roles', () {
    test('allows only student and teacher regardless of casing', () {
      expect(AuthInputValidator.isAllowedSignupRole('student'), isTrue);
      expect(AuthInputValidator.isAllowedSignupRole(' TEACHER '), isTrue);
      expect(AuthInputValidator.isAllowedSignupRole('admin'), isFalse);
      expect(AuthInputValidator.isAllowedSignupRole('parent'), isFalse);
      expect(AuthInputValidator.isAllowedSignupRole(''), isFalse);
    });
  });
}
