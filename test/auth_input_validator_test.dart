import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/presentation/viewmodels/auth_input_validator.dart';

void main() {
  group('AuthInputValidator email', () {
    test('accepts trimmed, ordinary and subdomain email addresses', () {
      expect(AuthInputValidator.isValidEmail(' admin@school.com '), isTrue);
      expect(AuthInputValidator.isValidEmail('teacher@mail.school.org'), isTrue);
    });
    test('rejects malformed addresses', () {
      for (final email in ['', 'admin', 'admin@', 'a..b@example.com', 'a@b..com', 'a b@example.com', '@example.com']) {
        expect(AuthInputValidator.isValidEmail(email), isFalse, reason: email);
      }
    });
  });
  group('AuthInputValidator full name', () {
    test('accepts names at supported length boundaries and trims whitespace', () {
      expect(AuthInputValidator.isValidFullName(' Al '), isTrue);
      expect(AuthInputValidator.isValidFullName('a' * 50), isTrue);
    });
    test('rejects too-short and too-long names', () {
      expect(AuthInputValidator.isValidFullName(' A '), isFalse);
      expect(AuthInputValidator.isValidFullName('a' * 51), isFalse);
    });
  });
  group('AuthInputValidator signup roles', () {
    test('allows only student, case-insensitively', () {
      expect(AuthInputValidator.isAllowedSignupRole('student'), isTrue);
      expect(AuthInputValidator.isAllowedSignupRole(' TEACHER '), isFalse);
    });
    test('does not allow teacher, admin or unknown roles', () {
      expect(AuthInputValidator.isAllowedSignupRole('admin'), isFalse);
      expect(AuthInputValidator.isAllowedSignupRole('parent'), isFalse);
      expect(AuthInputValidator.isAllowedSignupRole(''), isFalse);
    });
  });
}
