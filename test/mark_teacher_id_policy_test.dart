import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/utils/mark_teacher_id_policy.dart';

void main() {
  group('markTeacherIdForWrite', () {
    test('uses the signed-in teacher for a new mark', () {
      expect(
        markTeacherIdForWrite(currentTeacherId: ' new-teacher '),
        'new-teacher',
      );
    });

    test('preserves the original author after class reassignment', () {
      expect(
        markTeacherIdForWrite(
          currentTeacherId: 'new-teacher',
          existingTeacherId: ' original-teacher ',
        ),
        'original-teacher',
      );
    });

    test('rejects a missing current teacher ID', () {
      expect(
        () => markTeacherIdForWrite(currentTeacherId: ' '),
        throwsArgumentError,
      );
    });

    test('rejects malformed stored original author', () {
      expect(
        () => markTeacherIdForWrite(
          currentTeacherId: 'new-teacher',
          existingTeacherId: ' ',
        ),
        throwsFormatException,
      );
    });
  });
}
