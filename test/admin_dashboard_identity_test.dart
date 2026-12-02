import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/admin_dashboard_identity.dart';

void main() {
  const uid = 'firebase-auth-uid';
  const email = 'admin@school.test';

  group('Admin dashboard identity verification', () {
    bool verify({String? authUid = uid, String? authEmail = email,
      String profileUid = uid, String profileEmail = email,
      String role = 'admin'}) => AdminDashboardIdentity.isVerifiedAdmin(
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

    test('email comparison is case and whitespace insensitive', () {
      expect(verify(authEmail: ' ADMIN@SCHOOL.TEST ',
        profileEmail: 'admin@school.test '), isTrue);
    });

    test('rejects teacher or student profiles', () {
      expect(verify(role: 'teacher'), isFalse);
      expect(verify(role: 'student'), isFalse);
    });

    test('rejects missing authenticated identity', () {
      expect(verify(authUid: null), isFalse);
      expect(verify(authEmail: null), isFalse);
      expect(verify(authUid: '  '), isFalse);
    });
  });
}
