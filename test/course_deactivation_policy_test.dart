import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/policies/course_deactivation_policy.dart';

void main() {
  group('CourseDeactivationPolicy', () {
    test('allows deactivation when no active assignments or enrollments remain', () {
      expect(CourseDeactivationPolicy.blockedReason(
        activeAssignmentCount: 0, activeEnrollmentCount: 0), isNull);
    });

    test('blocks deactivation when active teacher assignments remain', () {
      expect(CourseDeactivationPolicy.blockedReason(
        activeAssignmentCount: 1, activeEnrollmentCount: 0), isNotNull);
    });

    test('blocks deactivation when active student enrollments remain', () {
      expect(CourseDeactivationPolicy.blockedReason(
        activeAssignmentCount: 0, activeEnrollmentCount: 2), isNotNull);
    });

    test('blocks deactivation when both relationship types remain', () {
      expect(CourseDeactivationPolicy.blockedReason(
        activeAssignmentCount: 1, activeEnrollmentCount: 3), isNotNull);
    });

    test('rejects invalid negative counts', () {
      expect(() => CourseDeactivationPolicy.blockedReason(
        activeAssignmentCount: -1, activeEnrollmentCount: 0), throwsArgumentError);
    });
  });
}
