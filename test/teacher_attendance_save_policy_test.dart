import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/utils/teacher_attendance_save_policy.dart';

void main() {
  group('canSaveTeacherAttendance', () {
    test('allows saving after roster and saved attendance load', () {
      expect(
        canSaveTeacherAttendance(
          rosterCount: 3,
          saving: false,
          loadingExisting: false,
          existingAttendanceLoadFailed: false,
        ),
        isTrue,
      );
    });

    test('blocks saving when loading existing attendance fails', () {
      expect(
        canSaveTeacherAttendance(
          rosterCount: 3,
          saving: false,
          loadingExisting: false,
          existingAttendanceLoadFailed: true,
        ),
        isFalse,
      );
    });

    test('blocks saving while existing attendance is loading', () {
      expect(
        canSaveTeacherAttendance(
          rosterCount: 3,
          saving: false,
          loadingExisting: true,
          existingAttendanceLoadFailed: false,
        ),
        isFalse,
      );
    });

    test('blocks saving for an empty roster or active save', () {
      expect(
        canSaveTeacherAttendance(
          rosterCount: 0,
          saving: false,
          loadingExisting: false,
          existingAttendanceLoadFailed: false,
        ),
        isFalse,
      );
      expect(
        canSaveTeacherAttendance(
          rosterCount: 3,
          saving: true,
          loadingExisting: false,
          existingAttendanceLoadFailed: false,
        ),
        isFalse,
      );
    });
  });
}
