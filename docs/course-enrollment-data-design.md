# Course and enrollment data design

- `courses/{courseId}`: course master data (name, code, description, grade level, active state and timestamps).
- `enrollments/{studentId_courseId}`: student/course relationship with class, section and active flag. Deterministic ID avoids duplicate enrollment records for the same pair.
- `course_assignments/{teacherId_courseId_class_section}`: teacher/course/class/section assignment relationship.

These collections are protected by Firestore Rules and currently admin-only. The repository provides course listing/creation/update/deactivation, enrollment/de-enrollment and teacher assignment operations. UI integration, broader teacher/student read permissions and linking attendance/marks are future work; this PR does not deploy rules.


# Class registry and assignment ID hardening

## Registry
- `school_classes/{className}` stores className, sections (string list), active and timestamps.
- Admin UI under Manage Sections can create classes and add/remove sections.
- Registry access is admin-only in Rules.

## Canonical assignment keys
- New `course_assignments` documents must use `{courseId}_{class}_{section}`.
- Firestore Rules validate the document ID against the payload for create/update.
- This UI-only rule does not automatically remove or migrate legacy records.

## Legacy assignment audit / migration
Firestore rules cannot enumerate or reconcile existing documents. Before production migration, export/query `course_assignments` and compare each document ID with the canonical key computed from its fields. Flag duplicate active assignments for a course/class/section, and legacy IDs (including teacher-prefixed keys). Resolve ownership conflicts manually. Back up the collection before deleting or rewriting records. Do not deploy rules or run migrations without approval.

## Compatibility caveat
Existing legacy documents can remain readable to admins and can be deleted, but may not be updated under the canonical ID rule unless their ID matches. Use a controlled migration/back-up process.
