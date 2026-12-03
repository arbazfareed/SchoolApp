# Phase 2 — Student attendance access

## Identity issue
School attendance records use the Firestore school-student document ID as `studentId`. That ID is not guaranteed to equal the Firebase Authentication UID. Comparing the two directly denied legitimate student accounts and could not safely establish ownership for legacy records.

## Admin-managed mapping
- Added `student_auth_links/{authUid}` as the explicit mapping from a Firebase Auth student account to one school student document ID.
- Only administrators can create, update or delete mappings. Rules verify the target school student document and that the target Auth profile exists with role `student`.
- A student can read only the mapping document at their own Auth UID. Students cannot list mappings or write them.
- The Admin Dashboard → Manage → Students → Edit Student form now offers **Link student login account**. It lists up to 100 student-role Auth profiles and excludes accounts already linked to a different school student record. The admin explicitly selects the intended account.
- Student Attendance resolves the authenticated UID through this mapping, then queries attendance by the existing school student ID. Firestore Rules permit only the mapped student to read those attendance records; admin and assigned-teacher access remains unchanged.
- Existing attendance and enrollment IDs are not rewritten.

## Student attendance history accuracy
- The Student Attendance weekly view now shows the complete absence history, including absences from prior weeks, sorted newest first; it no longer filters history to dates on or after the current week.
- Weekly day indicators distinguish excused-only days from absences so excused records are not shown as red absence markers.
- Pure unit tests cover historical absence inclusion, status filtering and newest-first ordering.

## Verification and rollout
- Firestore emulator tests cover own mapping reads, cross-account mapping denial, admin-only mapping writes, valid student-account targets, self attendance reads and cross-student query denial.
- A student without a mapping receives a clear instruction to contact the school administrator; the dashboard does not silently show an empty attendance history.
- The mapping must be created for each existing student account through the admin student edit screen. This PR does not bulk-migrate production records or deploy Firestore Rules.
- CI verifies emulator rules, Flutter tests and Android packaging. Live Firebase deployment and real account/device verification remain outstanding.
