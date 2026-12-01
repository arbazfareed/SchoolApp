import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/user_data_model.dart';

UserDataModel makeUser({String name = 'Ada Lovelace', String role = 'student'}) => UserDataModel(
  uid: 'uid-123', fullName: name, email: 'ada@example.com', role: role,
  createdAt: DateTime.utc(2026, 1, 1),
);

void main() {
  group('UserDataModel display helpers', () {
    test('initials use first and last names', () => expect(makeUser().initials, 'AL'));
    test('single name returns its initial', () => expect(makeUser(name: 'Ada').initials, 'A'));
    test('empty name safely returns U', () => expect(makeUser(name: '').initials, 'U'));
    test('role predicates normalize case', () {
      expect(makeUser(role: 'ADMIN').isAdmin, isTrue);
      expect(makeUser(role: 'Teacher').isTeacher, isTrue);
      expect(makeUser(role: 'STUDENT').isStudent, isTrue);
    });
    test('role colors map recognized roles and unknown role', () {
      expect(makeUser(role: 'admin').roleColor, 'red');
      expect(makeUser(role: 'teacher').roleColor, 'blue');
      expect(makeUser(role: 'student').roleColor, 'green');
      expect(makeUser(role: 'other').roleColor, 'grey');
    });
  });
  test('copyWith preserves identity and createdAt while updating fields', () {
    final original = makeUser();
    final updated = original.copyWith(fullName: 'Grace Hopper', role: 'teacher');
    expect(updated.uid, original.uid);
    expect(updated.createdAt, original.createdAt);
    expect(updated.fullName, 'Grace Hopper');
    expect(updated.role, 'teacher');
    expect(updated.email, original.email);
  });
}
