/// Validates the minimum enrollment data needed to look up a student's course.
///
/// Firestore Rules prevent new malformed records, but older records may still
/// exist. A single malformed record should not break the student's full list.
class StudentEnrollmentVisibilityPolicy {
  const StudentEnrollmentVisibilityPolicy._();

  static String? courseIdFromEnrollment(Map<String, dynamic> enrollment) {
    final value = enrollment['courseId'];
    if (value is! String) return null;
    final courseId = value.trim();
    return courseId.isEmpty ? null : courseId;
  }
}
