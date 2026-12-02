import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/admin_dashboard_identity.dart';

void main() {
  const uid = 'firebase-auth-uid';
  const email = 'admin@school.test';

  group('Admin dashboard identity verification', () {
    bool verify({
      String? authUid = uid,
      String? authEmail = email,
      String? profileUid = uid,
      String? profileEmail = email,
      String? role = 'admin',
    }) =>
        AdminDashboardIdentity.isVerifiedAdmin(
          authenticatedUid: authUid,
          authenticatedEmail: authEmail,
          profileUid: profileUid,
          profileEmail: profileEmail,
          profileRole: role,
        );

    test('accepts matching authenticated UID, email and admin role', () {
      expect(verify(), isTrue);
    });

    test('rejects a profile belonging to another UID', () {
      expect(verify(profileUid: 'different-user'), isFalse);
    });

    test('rejects a profile with a different email', () {
      expect(verify(profileEmail: 'someone-else@school.test'), isFalse);
    });

    test('normalizes email case and surrounding whitespace', () {
      expect(
        verify(
          authEmail: ' ADMIN@SCHOOL.TEST ',
          profileEmail: 'admin@school.test ',
        ),
        isTrue,
      );
    });

    test('rejects non-admin roles', () {
      expect(verify(role: 'teacher'), isFalse);
      expect(verify(role: 'student'), isFalse);
    });

    test('rejects missing or blank authenticated identity', () {
      expect(verify(authUid: null), isFalse);
      expect(verify(authUid: '  '), isFalse);
      expect(verify(authEmail: null), isFalse);
      expect(verify(authEmail: '  '), isFalse);
    });

    test('rejects missing or blank profile identity fields', () {
      expect(verify(profileUid: null), isFalse);
      expect(verify(profileUid: '  '), isFalse);
      expect(verify(profileEmail: null), isFalse);
      expect(verify(profileEmail: '  '), isFalse);
      expect(verify(role: null), isFalse);
      expect(verify(role: '  '), isFalse);
    });
  });
}
