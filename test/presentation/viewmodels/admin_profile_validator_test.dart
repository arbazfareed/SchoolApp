import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/presentation/viewmodels/admin_profile_validator.dart';

void main() {
  group('AdminProfileValidator', () {
    test('accepts admin role and case-insensitive matching email', () {
      expect(AdminProfileValidator.validate(uid: 'abc', profileEmail: 'ADMIN@school.test', profileRole: ' Admin ', authenticatedEmail: 'admin@school.test', profileExists: true), isNull);
    });
    test('reports missing UID document', () {
      expect(AdminProfileValidator.validate(uid: 'abc', profileEmail: null, profileRole: null, authenticatedEmail: 'admin@school.test', profileExists: false), contains('users/abc'));
    });
    test('rejects unsupported role', () {
      expect(AdminProfileValidator.validate(uid: 'abc', profileEmail: 'x@y.test', profileRole: 'owner', authenticatedEmail: 'x@y.test', profileExists: true), contains('owner'));
    });
    test('rejects mismatched email', () {
      expect(AdminProfileValidator.validate(uid: 'abc', profileEmail: 'other@y.test', profileRole: 'admin', authenticatedEmail: 'admin@y.test', profileExists: true), contains('Email mismatch'));
    });
    test('accepts student and teacher roles', () {
      for (final role in ['student', 'teacher']) {
        expect(AdminProfileValidator.validate(uid: 'abc', profileEmail: 'x@y.test', profileRole: role, authenticatedEmail: 'x@y.test', profileExists: true), isNull);
      }
    });
  });
}
