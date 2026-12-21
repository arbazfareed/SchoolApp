/// Guards course lifecycle changes against orphaned active relationships.
class CourseDeactivationPolicy {
  const CourseDeactivationPolicy._();

  static String? blockedReason({
    required int activeAssignmentCount,
    required int activeEnrollmentCount,
  }) {
    if (activeAssignmentCount < 0 || activeEnrollmentCount < 0) {
      throw ArgumentError('Active record counts cannot be negative.');
    }
    if (activeAssignmentCount == 0 && activeEnrollmentCount == 0) {
      return null;
    }
    return 'Deactivate the active teacher assignments and student enrollments before deactivating this course.';
  }
}
