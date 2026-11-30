# Phase 2 — Student attendance access design

## Scope
This branch adds a narrowly scoped Firestore permission and emulator tests to support a future student attendance dashboard.

## Identity assumption (must be confirmed/migrated)
Student attendance documents store `studentId`. This rule grants self-read only when `studentId == request.auth.uid`. This is safe only if the school's enrollment and attendance record studentId values are Firebase Authentication UIDs. Existing records that use separate school student IDs will not match and will remain inaccessible to students until an admin-controlled mapping/migration is implemented. Do not change or expose student profiles to solve this.

## Security behavior
- Admin reads remain unchanged.
- Assigned teacher attendance reads remain unchanged.
- Students can read attendance records only when their auth UID equals the record's studentId.
- Student write/delete access remains denied.
- No rules deployment or live-data migration is included.

## Next
Verify the school's studentId-to-auth UID mapping and implement the student dashboard UI against verified identity records. Emulator tests cover self-read and cross-student denial.
