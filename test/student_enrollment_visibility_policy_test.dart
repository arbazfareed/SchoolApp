import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/policies/student_enrollment_visibility_policy.dart';

void main() {
  group('StudentEnrollmentVisibilityPolicy.courseIdFromEnrollment', () {
    test('returns a valid course ID', () {
      expect(
        StudentEnrollmentVisibilityPolicy.courseIdFromEnrollment(
          {'courseId': 'course-123'},
        ),
        'course-123',
      );
    });

    test('trims surrounding whitespace', () {
      expect(
        StudentEnrollmentVisibilityPolicy.courseIdFromEnrollment(
          {'courseId': '  course-123  '},
        ),
        'course-123',
      );
    });

    test('rejects a missing or empty course ID', () {
      expect(
        StudentEnrollmentVisibilityPolicy.courseIdFromEnrollment({}),
        isNull,
      );
      expect(
        StudentEnrollmentVisibilityPolicy.courseIdFromEnrollment(
          {'courseId': '   '},
        ),
        isNull,
      );
    });

    test('rejects a course ID with an unexpected data type', () {
      expect(
        StudentEnrollmentVisibilityPolicy.courseIdFromEnrollment(
          {'courseId': 123},
        ),
        isNull,
      );
      expect(
        StudentEnrollmentVisibilityPolicy.courseIdFromEnrollment(
          {'courseId': null},
        ),
        isNull,
      );
    });
  });
}
