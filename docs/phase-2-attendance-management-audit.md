# Phase 2 Task #44 — Attendance Management Audit and Design

## Baseline
- Main at audit baseline: 3818012e1fa79402772a99ecd72ca1ca6ab855d5 (PR #43 merged).
- PR #43 CI was verified successful: Firestore Rules Tests, Flutter CI, Android APK Build.

## Findings
- Historical baseline findings (before the attendance implementation sequence): the student attendance screen and admin report were UI mocks, and attendance records had no dedicated collection or scoped Rules. Those baseline findings are superseded by the implementation sections below.
- The current implementation uses `attendance_records`, linked student identity through `student_auth_links`, scoped student/teacher/admin Rules, Firestore-backed student attendance history, and real admin date-range reports.
- Student documents retain a legacy `attendancePercent` field; it is not authoritative for attendance events.
- Students are stored in `students/{studentId}`; enrollments are in `enrollments/{enrollmentId}`, and teacher assignments use canonical course_class_section IDs.
- No live Firebase records were inspected, and no Rules were deployed.

## Proposed record design
Use attendance_records/{recordId}, where recordId is a deterministic, normalized student-class-section-date identifier (date represented in school-local calendar form). Each document includes studentId, class, section, dateKey, status (present/absent/late/excused), markedBy, createdAt, updatedAt, and optional note. Records must validate the key and payload and prevent changing student/class/section/dateKey/createdAt after creation. Status changes are controlled and audited by updatedAt/markedBy.

## Access-control design (to validate before implementation)
- Admins can create/read/update attendance across classes.
- Teachers may access attendance only for a class/section/course where an active canonical course_assignment exists for their UID. Teacher assignment is checked against class and section, and preferably course context.
- Student access should be narrowly scoped to their own attendance documents; confirm identity mapping before enabling. Students collection is admin-only today and the profile UID linkage must be verified.
- Avoid trusting client-provided markedBy; it must equal the authenticated UID.
- Prevent arbitrary collection queries that would bypass scope; Rules query constraints and data shape must be tested.

## Implementation sequence
1. Add attendance model and repository with date-key handling, validation, duplicate prevention, and bounded queries.
2. Add/verify teacher authorization and attendance Rules, keeping admins and assigned teachers scoped.
3. Implement teacher roster selection and bulk mark/save UX using enrolled students and active class registry.
4. Replace student mock dashboard with actual attendance data.
5. Replace admin report mock with real aggregates and date filters.
6. Expand Rules tests, Flutter tests, CI, and APK verification.

## Safety / deployment
All work remains in a PR. No production data migration, live audit, or Rules deployment without explicit approval.


## Teacher attendance saved-record load failure protection
- The teacher attendance screen previously enabled Save after a failed read of existing attendance. Since unselected students default to Present, a subsequent save could overwrite statuses that were already stored in Firestore.
- Existing-attendance read failures now remain visible as a retryable error banner. Status chips and Save remain disabled until the saved records load successfully.
- The save method also checks the failure state defensively, so bypassing the disabled button cannot write default statuses after a failed read.
- Pure policy tests cover successful load, read failure, loading state, empty roster and an active save. This is source/CI coverage; live Firestore failure behavior still requires runtime verification.

## Admin absence call follow-up register
- Added an Admin Dashboard → Manage → Absence Follow-up screen for a selected school-local date (defaults to today).
- The register reads recorded absent attendance entries, de-duplicates students across courses, joins the existing student record, and displays the saved guardian phone number from `additionalData.phone`.
- Admins can open the phone dialer and separately record that the call was completed, including the reason reported by the parent/guardian. The follow-up record is separate from attendance status and does not change an absence into an excused or present record.
- Class and section filters use the active `school_classes` registry; no fixed class list or upper grade limit is embedded. Sorting places Nursery first, Prep/KG next, then numbered classes, followed by other configured class names.
- Follow-up documents are admin-only under Firestore Rules. Deploy updated `firestore.rules` to the live Firebase project before using this screen.
- This screen reports students already marked absent for the selected date. It does not automatically mark students absent, send SMS, or prove that a phone call was connected; the admin records the outcome after speaking with the family.

## Absence follow-up full-day accuracy
- The call register now distinguishes confirmed full-day absence from mixed course-level attendance records.
- A student is eligible for the parent-call workflow only when every recorded attendance row for that student/date is `absent`. If any row is `present`, `late`, or `excused`, the entry is flagged for admin review and Call / Mark Called actions are withheld.
- This prevents a single course's absent mark from being treated automatically as proof that the student did not reach school.
- Pure policy tests cover all-absent, mixed present/late/excused, and empty record sets.


## Student weekly chart mixed-course accuracy
- Student attendance records are stored per course. The weekly chart previously colored a day green whenever any course was present/late, even if another course on that same day was marked absent or excused.
- Added a pure day-status aggregation that classifies each date as attended, all-records-absent, excused, mixed, or no records. Mixed records now have a distinct color and tooltip, so one course's presence cannot hide another course's absence.
- Added a visible legend and unit coverage for present+late, all-absent, present+absent, attended+excused, absent+excused, all-excused, and empty days.
- The overall and monthly percentages remain course-record based and are labeled as record counts; this change only corrects the per-day visual summary.
- CI coverage does not replace verification against live Firestore data or a physical device.


## Admin attendance report Firestore index coverage
- The report screen already issues Firestore-backed class/section/date-range queries; it was not still using placeholder data.
- The deployed index manifest previously contained only the student history index. The Admin report query filters by class and section, applies inclusive dateKey bounds, orders by dateKey, and optionally filters courseId. Those query shapes need dedicated composite indexes; without them, Firestore can reject report generation with a missing-index error in the live project.
- Added separate composite indexes for class + section + dateKey and class + section + courseId + dateKey, preserving the ascending date order used by `AttendanceRepository.classRange`.
- Added Jest regression tests that inspect the Firebase index manifest and fail if either supported report query loses its required index.
- The manifest is registered in `firebase.json`; deploy the updated indexes to the target Firebase project before relying on the Admin report. Emulator Rules tests do not prove production composite indexes are deployed.


## Attendance record parsing resilience
- Attendance documents are stored data and can outlive schema changes. The previous parser force-cast every required field and used an enum lookup that threw on unknown statuses; one malformed document could fail an entire student history or admin report.
- Added a tolerant parser that validates identifiers, calendar date keys, status values, timestamps, and optional notes. It accepts Firestore timestamps plus legacy DateTime/ISO timestamp representations.
- Repository list reads now skip malformed documents and log their document IDs; a malformed document no longer blocks valid attendance records from loading. Single-record reads return no record when the stored document is invalid. The model's strict parser remains available and throws a descriptive FormatException for callers that require strict behavior.
- Unit tests cover valid parsing, legacy timestamp representations, unknown status, missing fields, invalid dates, malformed timestamps/notes, and round-trip serialization.
- Skipped records are visible only in application debug logs; administrators should review those logs and correct the underlying Firestore documents. No production records are modified automatically.


## Assessment mark record parsing resilience
- Mark records previously force-cast every field and numeric/timestamp value. A malformed or older document could throw while mapping a live student marks stream or an admin/teacher class assessment stream, preventing the entire result set from rendering.
- Added tolerant parsing for required identifiers and assessment metadata, finite numeric scores, positive maximum scores, score bounds, and date/createdAt/updatedAt values. Firestore Timestamp, DateTime and ISO timestamp representations are accepted.
- Student and class mark streams now skip invalid documents and log their document IDs instead of failing the whole stream. The model's strict parser remains available and throws a descriptive FormatException for invalid documents.
- Assessment save input now validates student IDs and numeric scores before creating a Firestore batch, avoiding unchecked casts and partial client-side preparation failures.
- Tests cover valid and legacy values, missing fields, malformed timestamps, non-finite/out-of-range scores, and serialization round trips. Skipped records remain in Firestore and require administrator review; no production data is rewritten.
- CI coverage does not replace verification against live Firestore data or a physical device.

## Attendance history after course completion
- Completing/deactivating a course and its enrollment/teacher assignment must not erase historical attendance records.
- Linked students continue to read their own previously recorded attendance through `student_auth_links`, and administrators retain report access after the course is inactive.
- Once the enrollment and teacher assignment are inactive, the former assigned teacher cannot read or create/update attendance through the old assignment. New attendance writes remain blocked by the active-enrollment and active-assignment checks.
- Added Firestore emulator regression coverage for the full lifecycle: historical student/admin reads succeed, former-teacher reads and writes fail, and students cannot delete records.
- This is a security-rule regression test and does not change course completion behavior or migrate/deploy production data.
