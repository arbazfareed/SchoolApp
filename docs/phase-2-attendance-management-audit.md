# Phase 2 Task #44 — Attendance Management Audit and Design

## Baseline
- Main at audit baseline: 3818012e1fa79402772a99ecd72ca1ca6ab855d5 (PR #43 merged).
- PR #43 CI was verified successful: Firestore Rules Tests, Flutter CI, Android APK Build.

## Findings
- Existing student attendance screen is a UI mock: simulated delay, hard-coded attendance percentage, weekly values, absent dates, and monthly figures. No attendance Firestore reads are present.
- Admin attendance report is also a mock: class/section/date filters and totals are hard-coded.
- Student documents have a legacy attendancePercent field; it is currently admin-only via Rules. This field should not be treated as authoritative for attendance events.
- Current Firestore Rules deny access to unlisted collections; no attendance collection is defined.
- Students are stored in students/{studentId}; enrollments are in enrollments/{enrollmentId}, and teacher assignments use canonical course_class_section IDs. The existing Rules currently limit student/enrollment/assignment reads to admins.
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
