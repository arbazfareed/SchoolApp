# Course and enrollment data design

- `courses/{courseId}`: course master data (name, code, description, grade level, active state and timestamps).
- `enrollments/{studentId_courseId}`: student/course relationship with class, section and active flag. Deterministic ID avoids duplicate enrollment records for the same pair.
- `course_assignments/{teacherId_courseId_class_section}`: teacher/course/class/section assignment relationship.

These collections are protected by Firestore Rules and currently admin-only. The repository provides course listing/creation/update/deactivation, enrollment/de-enrollment and teacher assignment operations. UI integration, broader teacher/student read permissions and linking attendance/marks are future work; this PR does not deploy rules.
