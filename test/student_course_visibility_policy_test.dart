import 'package:flutter_test/flutter_test.dart';
import 'package:schoolapp/data/policies/student_course_visibility_policy.dart';

void main() {
  const enrollment = {
    'studentId': 'student-1',
    'courseId': 'math',
    'class': 'Grade 5',
    'section': 'A',
    'active': true,
  };
  const course = {'active': true, 'gradeLevel': 'Grade 5'};
  const assignment = {
    'active': true,
    'courseId': 'math',
    'class': 'Grade 5',
    'section': 'A',
    'teacherId': 'teacher-1',
  };
  const teacher = {'role': 'teacher', 'accountDisabled': false};
  const schoolClass = {'active': true, 'sections': ['A', 'B']};

  bool visible({
    Map<String, dynamic> enrollmentOverride = const {},
    Map<String, dynamic> courseOverride = const {},
    Map<String, dynamic> assignmentOverride = const {},
    Map<String, dynamic> teacherOverride = const {},
    Map<String, dynamic> classOverride = const {},
  }) => StudentCourseVisibilityPolicy.isVisible(
    enrollment: {...enrollment, ...enrollmentOverride},
    course: {...course, ...courseOverride},
    assignment: {...assignment, ...assignmentOverride},
    teacher: {...teacher, ...teacherOverride},
    schoolClass: {...schoolClass, ...classOverride},
  );

  test('shows a course only when its complete placement is active', () {
    expect(visible(), isTrue);
  });

  test('hides inactive enrollment or course', () {
    expect(visible(enrollmentOverride: {'active': false}), isFalse);
    expect(visible(courseOverride: {'active': false}), isFalse);
  });

  test('hides a course when its assignment is inactive or mismatched', () {
    expect(visible(assignmentOverride: {'active': false}), isFalse);
    expect(visible(assignmentOverride: {'teacherId': 'other-teacher'}), isTrue);
    expect(visible(assignmentOverride: {'section': 'B'}), isFalse);
  });

  test('hides a course when its assigned teacher is unavailable', () {
    expect(visible(teacherOverride: {'accountDisabled': true}), isFalse);
    expect(visible(teacherOverride: {'role': 'student'}), isFalse);
  });

  test('hides a course when its class or section is unavailable', () {
    expect(visible(classOverride: {'active': false}), isFalse);
    expect(visible(classOverride: {'sections': ['B']}), isFalse);
  });

  test('hides a course when its grade no longer matches enrollment class', () {
    expect(visible(courseOverride: {'gradeLevel': 'Grade 6'}), isFalse);
  });
}
