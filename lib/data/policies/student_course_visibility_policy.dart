/// Defines when an active enrollment may be shown in a student's course list.
/// Mirrors the placement checks enforced by Firestore course-read rules.
class StudentCourseVisibilityPolicy {
  const StudentCourseVisibilityPolicy._();

  static bool isVisible({
    required Map<String, dynamic> enrollment,
    required Map<String, dynamic> course,
    required Map<String, dynamic> assignment,
    required Map<String, dynamic> teacher,
    required Map<String, dynamic> schoolClass,
  }) {
    final courseId = (enrollment['courseId'] ?? '').toString();
    final className = (enrollment['class'] ?? '').toString();
    final section = (enrollment['section'] ?? '').toString();
    final teacherId = (assignment['teacherId'] ?? '').toString();
    final sections = schoolClass['sections'];

    return enrollment['active'] == true &&
        courseId.isNotEmpty &&
        className.isNotEmpty &&
        section.isNotEmpty &&
        course['active'] == true &&
        course['gradeLevel'] == className &&
        assignment['active'] == true &&
        assignment['courseId'] == courseId &&
        assignment['class'] == className &&
        assignment['section'] == section &&
        teacherId.isNotEmpty &&
        teacher['role'] == 'teacher' &&
        teacher['accountDisabled'] != true &&
        schoolClass['active'] == true &&
        sections is List &&
        sections.contains(section);
  }
}
