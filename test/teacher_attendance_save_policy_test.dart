import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/utils/teacher_attendance_save_policy.dart';

void main() {
  group('canSaveTeacherAttendance', () {
    test('allows saving when every roster member has a status', () {
      expect(
        canSaveTeacherAttendance(
          rosterCount: 3,
          unmarkedCount: 0,
          saving: false,
          loadingExisting: false,
          existingAttendanceLoadFailed: false,
        ),
        isTrue,
      );
    });

    test('blocks saving while any student remains unmarked', () {
      expect(
        canSaveTeacherAttendance(
          rosterCount: 3,
          unmarkedCount: 1,
          saving: false,
          loadingExisting: false,
          existingAttendanceLoadFailed: false,
        ),
        isFalse,
      );
    });

    test('blocks saving when existing attendance loading fails or is pending', () {
      for (final state in [(true, false), (false, true)]) {
        expect(
          canSaveTeacherAttendance(
            rosterCount: 3,
            unmarkedCount: 0,
            saving: false,
            loadingExisting: state.$1,
            existingAttendanceLoadFailed: state.$2,
          ),
          isFalse,
        );
      }
    });

    test('blocks saving for an empty roster or active save', () {
      expect(
        canSaveTeacherAttendance(
          rosterCount: 0,
          unmarkedCount: 0,
          saving: false,
          loadingExisting: false,
          existingAttendanceLoadFailed: false,
        ),
        isFalse,
      );
      expect(
        canSaveTeacherAttendance(
          rosterCount: 3,
          unmarkedCount: 0,
          saving: true,
          loadingExisting: false,
          existingAttendanceLoadFailed: false,
        ),
        isFalse,
      );
    });
  });
}
