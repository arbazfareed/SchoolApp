# Phase 2 — Dashboard Integration Audit

## Scope
Track verified dashboard integration gaps after the admin identity and navigation work. This is a source-code and CI audit, not a live Firebase inspection.

## Admin identity — current coverage
- The dashboard uses the authenticated Firebase UID/email and the loaded Firestore profile to verify its welcome-card identity.
- `AdminDashboardIdentity` is a pure helper, allowing identity checks to run without a live Firebase project.
- `test/admin_dashboard_identity_test.dart` already covered matching identity, UID mismatch, email mismatch, role mismatch, and missing authenticated identity.
- The generic `test/widget_test.dart` was only an arithmetic smoke test and provided no dashboard coverage; it has been removed rather than retained as misleading duplicate coverage.
- This PR extends the existing identity test suite for missing/blank profile UID, email and role, and strengthens the helper to reject incomplete profile data.

## Confirmed integration gaps (separate follow-up work)
- **Announcements:** dashboard announcements now use the shared Firestore-backed view model; creation uses the authenticated admin identity and updates preserve immutable author/creation metadata (merged in PR #105).
- **Reports:** attendance and student report screens already query Firestore and calculate summaries. This follow-up optimizes student reports to constrain Firestore reads to the selected inclusive date range, with a matching composite index and emulator query coverage.
- **Authentication lifecycle:** `AuthViewModel` now accepts an `AuthRepository` contract, while `FirebaseRepository` remains the production implementation and the default constructor behavior is unchanged. A fake repository drives isolated tests for successful profile verification, missing profile fail-closed behavior, invalid role, credential failure, sign-out, auth events emitted during explicit sign-in, and stale profile reads during account switching. Live Firebase/device verification remains a separate requirement.
- **Authorization:** dashboard visibility is not an authorization boundary. Firestore Security Rules and server-side data access must enforce roles and scope.

## Test strategy
1. Keep one authoritative pure identity test suite; extend it rather than adding overlapping smoke tests.
2. Keep AuthViewModel lifecycle tests on the injected fake repository; cover explicit-login stream events and account-switch races without connecting unit tests to a real Firebase project.
3. Implement announcements persistence only after confirming the existing Firestore collection/schema and security rules.
4. Keep reports on existing repository contracts; test inclusive date-range queries, report boundaries, empty data and failures.
5. Never loosen production Firestore Rules to make tests pass.

## Safety and verification limits
- Do not deploy Rules or mutate production records as part of this audit.
- Passing unit/widget tests and CI do not prove live Firebase data or physical-device behavior.

## Admin announcements — implementation in progress
- The admin dashboard now reads its recent active announcements from the shared `AnnouncementViewModel` instead of rendering hard-coded examples.
- The app registers `AnnouncementViewModel` at the application provider level, so the dashboard and management screen share the same state.
- The management screen creates announcements with the authenticated admin UID/profile name; it no longer writes the placeholder author ID.
- Repository updates now write only mutable announcement fields. The existing `authorId` and `createdAt` values are preserved to satisfy the immutable-field Firestore Rules.
- Soft-delete remains an `isActive: false` update and is covered by an authorization rules test.
- The existing management screen provides create, edit, and soft-delete UI; live behavior still depends on the deployed Firebase Rules matching the checked-in rules.

## Verification boundary
- These changes have not yet been verified against a live Firebase project or physical device.
- CI for the new branch must pass before merge. In particular, verify the announcement rules tests and Flutter analysis/build.
- The current repository catches Firestore read errors and may show an empty state when access is denied; this should not be mistaken for proof that the collection contains no announcements.

## Student attendance report query optimization — implementation in progress
- Student attendance reports now pass the selected start/end dates into `AttendanceRepository.studentHistory`, so Firestore filters by student UID and inclusive `dateKey` boundaries rather than downloading the full history and filtering locally.
- The repository validates non-empty student IDs, requires both date boundaries together, and rejects reversed ranges.
- Added the `attendance_records(studentId ASC, dateKey DESC)` composite index and registered it in `firebase.json`.
- Added Firestore Rules emulator coverage asserting that the admin report query includes both boundary dates and excludes dates outside the range and other students.
- Deploy the index with the project's Firebase deployment process before relying on the optimized query in production. No live Firebase data or device test is claimed.

## Report CSV export — implementation in progress
- Both attendance report screens now pass their generated CSV content to a shared export helper and share it as a named `.csv` file through the platform share sheet.
- The action labels/icons now say “Share CSV” rather than presenting clipboard copy as a download.
- Export failures are surfaced to the user instead of silently appearing successful.
- The helper uses UTF-8 bytes and the `text/csv` MIME type. Verify the share/save behavior on Android and web separately; CI cannot establish device-level share-sheet behavior.


## Report reliability and CSV serialization — implementation in progress
- Both report screens now use one tested CSV encoder so escaping, commas, embedded quotes, multiline notes, Unicode names and empty cells are handled consistently.
- CSV records use CRLF separators and quote every field; the share helper continues to deliver UTF-8 CSV bytes.
- Class attendance range queries now reject missing class/section values and reversed calendar-date ranges before constructing a Firestore query.
- Existing attendance summary tests cover all statuses, empty and excused-only reports, zero/full rates, and mixed rates. Existing date-range tests cover daily, Monday-to-Sunday weekly, leap-year monthly, December rollover and yearly boundaries.
- Flutter tests and CI are required for this branch. Share-sheet behavior and live Firestore index deployment still require platform/project verification.


## Attendance report stale-response protection — implementation in progress
- Changing class, section, course, reporting period or anchor date invalidates any in-flight report request and clears results belonging to the previous filter selection.
- A monotonically increasing request token prevents a delayed Firestore response from overwriting a newer report or a cleared filter state.
- Pure unit tests cover invalidation and latest-request-wins behavior. This is client-side race protection; live Firestore/device behavior still requires runtime verification.


## Report empty-state accuracy — implementation in progress
- Attendance and student reports now distinguish an initial/unsubmitted report from a successful query that returned zero rows.
- A successful empty query displays a filter-specific no-records message instead of prompting the user to generate the report again.
- The student report also explicitly reports an empty student registry after loading completes without results.
- Errors remain separate from empty results; a failed Firestore request is not presented as proof that no records exist.


## Admin dashboard action routing — implementation in progress
- The admin Manage Students route previously resolved to the teacher class student-list widget because both screens exported a `StudentListScreen` name and the admin import was hidden. The route generator now aliases the admin screen explicitly and opens the admin registry-backed list.
- The “Add Student” quick action now opens the dedicated student-entry form directly instead of first opening the student list.
- The previous “Add Teacher” label pointed to the legacy assignment wrapper, which opens the enrollment/teacher-allocation workflow rather than a teacher-profile creation form. It is now accurately labelled “Assign Teacher”.
- The Manage section now labels the teacher workflow as “Teacher Assignments” and distinguishes student course enrollment, avoiding the false claim that this screen manages teacher profiles.
- This corrects dashboard labels and destinations only; a dedicated teacher-profile CRUD screen is still a separate feature gap.


## Admin teacher directory — implementation in progress
- Added a dedicated read-only Teacher Directory backed by the existing `users` collection filtered to `role == teacher`.
- The directory supports live updates, name/email search, deterministic name sorting, loading, empty, no-match and permission/error states.
- Registered the previously declared but unrouted `manageTeachers` route, added it to the Manage section, and changed the admin Teachers bottom-navigation destination to the directory.
- Kept teacher assignment and student enrollment in the existing enrollment workflow. This directory intentionally does not create/delete Firebase Authentication accounts or mutate teacher roles; those operations require a separate, secure account-provisioning lifecycle.
- Added Firestore Rules emulator coverage asserting that admins can query teacher profiles and non-admin teachers cannot query the directory.
- CI must pass before merge. The app still requires a live Firebase/device check to confirm the deployed rules and existing teacher profile data.


## Admin teacher profile details — implementation in progress
- Teacher Directory rows now open a dedicated read-only profile details screen using the selected Firestore document ID (not an assumed Auth UID).
- The details screen streams the selected `users/{documentId}` record, re-checks that its role is still `teacher`, and handles deleted, changed-role, loading and permission/error states.
- Displays account email/role and available registration/last-login metadata, plus only recognized contact/professional fields (`phone`, `subject`, `department`, `qualification`, `experience`, `address`) from the existing profile or `additionalData` map.
- This screen does not edit profile data or Firebase Authentication accounts. Secure teacher creation, updates, role changes and account deletion remain a separate privileged provisioning workflow.
- Flutter CI, Firestore Rules Tests and Android APK Build must pass before merge; live Firebase and physical-device behavior remain unverified.


## Secure admin teacher account provisioning — implementation in progress
- Added a Firebase callable function, `createTeacherAccount`, in the `us-central1` region. It verifies the caller's Firebase Auth identity and independently reads `users/{callerUid}` through the Admin SDK; only a profile whose role is exactly `admin` may proceed.
- The function creates the teacher's Firebase Authentication account and the matching `users/{newUid}` Firestore profile with a server timestamp and a fixed `teacher` role. It accepts only bounded, recognized optional profile fields and never returns or stores the temporary password.
- If profile creation fails after Auth account creation, the function attempts to delete the new Auth account to avoid leaving a half-created teacher.
- Added an Admin Dashboard Manage action and a Teacher Directory add action that open the new Create Teacher Account form. The form invokes the callable function; the Flutter client does not create teacher Auth accounts.
- Public signup now exposes and validates only the student role. The Firestore Rules self-create path also accepts only student profiles, so modified clients cannot self-provision teacher profiles.
- Added callable-handler unit tests for unauthenticated/non-admin denial, missing admin profiles, invalid input, fixed teacher role/profile creation, and rollback. Added a separate GitHub Actions workflow for Functions tests and extended the Firestore Rules emulator test to reject self-created teacher profiles.
- Deployment is a separate required step: deploy `createTeacherAccount` and the updated Firestore Rules to the intended Firebase project. Cloud Functions deployment generally requires Blaze billing and enabled Google Cloud APIs. Do not treat a passing CI run as proof that the callable is deployed or production billing is configured.
- The temporary password is chosen by the administrator and must be shared securely with the teacher, who should change it after first sign-in. Email verification is set false; this app does not yet enforce verified email at login.
- This feature does not edit, promote, disable or delete existing accounts. Live Firebase provisioning and physical-device navigation remain unverified.


## Secure teacher profile and account status management — implementation in progress
- Teacher Profile now exposes admin-only edit controls for the teacher's name and recognized professional/contact fields. The client sends changes to `updateTeacherProfile`; the callable independently verifies admin role, validates an allowlist, and keeps role, email and UID protected.
- The callable synchronizes Firebase Auth display name and Firestore profile data, with a best-effort rollback of the Auth display name if the profile write fails.
- Admins can disable and reactivate teacher sign-in using `setTeacherAccountDisabled`. Firebase Authentication is updated server-side and the profile records `accountDisabled` plus a server timestamp. A failed profile write triggers a best-effort Auth-state rollback. Firestore Rules now gate teacher-only announcements, assignments, enrollments, attendance and marks with the profile's `accountDisabled` flag, protecting data even while an existing ID token remains unexpired.
- Permanent deletion is deliberately excluded until dependent attendance, assignments and historical records have a documented retention/anonymization policy.
- Node unit tests cover admin authorization, invalid/protected fields, profile update, disable/reactivate, missing/non-teacher profiles and rollback paths. CI must pass before merge; callable deployment and live app behavior remain separate verification steps.


## Admin teacher directory pagination — implementation in progress
- The Teacher Directory now loads its first 50 teacher profiles as a live Firestore query instead of downloading the entire teacher collection.
- Additional records load on demand in pages of 50 using a document-ID cursor; the UI reports how many records are loaded and makes clear that search applies to loaded records.
- The first page remains live. Additional pages are fetched when requested, and duplicate IDs are removed when live first-page updates overlap a fetched page.
- Added Firestore Rules emulator coverage for admin-authorized bounded pagination and cursor continuation.
- This limits the initial directory read; it does not provide full-text server-side search. Live Firebase performance and device scrolling still require runtime verification.


## Admin student registry pagination — implementation in progress
- Admin Student List fetches Firestore records in pages of 50, ordered by `createdAt` descending, using the last document as a cursor and one extra record to detect another page.
- The screen appends subsequent pages on demand and de-duplicates by Firestore document ID. Refresh and returning from add/edit restart from the first page.
- Search, class and section filters apply to records loaded so far. If no loaded records match but more pages exist, the screen explains that more records can be loaded instead of claiming the complete registry has no matches.
- Removed the duplicate eager fetch from `StudentViewModel`; the Student List screen owns the initial load. Request-generation checks prevent older page responses from overwriting a newer refresh.
- Live Firebase/device behavior still requires separate verification. Documents without the ordered `createdAt` field are not returned by this query and should be migrated or handled separately if they exist.


## Admin enrollment student picker pagination — implementation in progress
- Replaced the unbounded students collection live read in the Enrollment & Teacher Assignments screen with a class-scoped Firestore query.
- The picker loads 50 student records per page, uses the document ID as a stable cursor, and offers on-demand continuation. It only requests students matching the selected course's grade; registered-section eligibility is checked before a student can be selected.
- Changing the course resets the picker and its cursor, and stale page responses are ignored.
- Added Firestore Rules emulator coverage for bounded first-page reads, cursor continuation, and exclusion of other grades.
- Search is not full-text/server-side; the current picker narrows by grade and registered sections. Live Firebase query/index behavior and device interaction still require runtime verification.


## Student form class/section registry integration
- Replaced the Add/Edit Student form's hard-coded Grade 1–10 and A–E dropdown options with the active `school_classes` registry managed by Admin → Class & Section Registry.
- The selected class now controls the available sections; changing class clears the previous section so an invalid class/section pair cannot be submitted.
- Class registry loading and permission/network errors are distinct from an empty registry. Saving remains disabled until a valid registered class and section are selected.
- Existing student records with legacy class/section values remain visible in edit mode so administrators can review and repair them instead of losing the stored selection.
- Added parser unit coverage for inactive classes, malformed sections, duplicates and legacy document IDs, plus Firestore Rules coverage for admin-only registry list reads.
- This is a source/CI integration change. It does not deploy Firestore Rules or verify the live Firebase project/device.

- Follow-up correction: edit mode is established before the class-registry stream can refresh the form, and registry updates preserve a student's existing legacy class/section display values. Such legacy pairs remain non-submittable until replaced with an active registered pair.


## Class registry navigation and legacy-record consistency
- The Classes Management list now reads the full `school_classes` collection without ordering by `className`, so legacy documents missing that field are not silently omitted.
- Class rows now open the section editor for the exact tapped document instead of opening a generic editor that silently selected the first class.
- The section editor uses the same unordered read and deterministic client-side sorting, and labels legacy records using their document IDs.
- Legacy records that do not satisfy the canonical Firestore Rules schema are explicitly read-only in the section editor; the UI does not imply that section updates will succeed.
- This is source-level behavior; deployed Rules, legacy production data, and physical-device navigation still require runtime verification.


## Admin student registry pagination — legacy record compatibility
- The paginated Student List query now orders by Firestore document ID instead of `createdAt`.
- This prevents Firestore's `orderBy('createdAt')` behavior from silently excluding older student documents that do not contain that field.
- Pagination remains bounded to 50 records plus one sentinel and uses the last document as the cursor; the stable document-ID ordering is deterministic across pages.
- Trade-off: the list is now ordered by document ID, not newest-created first. Existing client-side search and filters still apply only to loaded pages.
- Added Firestore Rules emulator coverage that seeds a student without `createdAt` and verifies it appears in the first page with no duplicates across the next page.
- This does not migrate legacy documents or change report ordering. Live Firebase query behavior and device scrolling still require runtime verification.


## Student repository legacy-read compatibility
- The remaining unbounded `getAllStudents` and `getStudentsStream` reads no longer order by `createdAt`, because Firestore excludes documents that do not contain an ordered field.
- Both reads now use deterministic document-ID ordering, matching the paginated Admin Student List and including legacy student documents without `createdAt`.
- The trade-off is that these repository reads no longer promise newest-first ordering; callers should not assume creation-date order.
- The student model continues to supply its existing fallback timestamp for legacy documents; this change does not rewrite or migrate stored records.
- Firestore emulator coverage already exercises the legacy missing-`createdAt` query behavior in the student registry pagination test. CI and any additional call-site-specific tests must pass before merge; live Firebase/device behavior remains unverified.


## Admin dashboard live overview metrics — implementation in progress
- Added a compact School Overview section with Firestore aggregate counts for registered student records and teacher accounts.
- Counts are fetched independently of the welcome-card identity display and are sourced from the existing `students` and `users` collections; teacher totals are filtered by `role == teacher`.
- Loading, successful zero-count, missing-result and read-error states are distinct. A failed or permission-denied query is never displayed as a zero count, and administrators can retry.
- Added a source interface and widget tests for loading, populated results, successful zero results, error handling and retry.
- The queries rely on existing admin read permissions. CI can validate compilation and tests but does not prove that deployed Firestore Rules or live project data are configured correctly.


## Admin Dashboard class-wise student register
- Added a dedicated **Students by class** section to the Admin Dashboard, sourced from the active `school_classes` registry rather than hard-coded grade names.
- Each active class displays its registered student total and per-section totals. Counts use Firestore aggregation queries against the existing `students` collection; read failures remain visible and retryable rather than being shown as zero.
- Selecting a class opens the existing admin student registry with that class preselected. The student query is now class-scoped at Firestore and retains document-ID pagination, so the screen can load the complete class register in pages rather than filtering only the first global page.
- The existing student cards continue to expose the student name, roll number, section, attendance percentage and edit actions; selecting a student opens the existing full record form with the remaining saved profile details.
- The class-wise section is a dashboard entry point and summary; it does not duplicate student records or alter enrollment/attendance data. Verify deployed admin read permissions and live Firestore data separately; CI cannot prove production configuration or device rendering.


## Admin Dashboard date-wise class attendance
- Added a date-selectable attendance overview to the Admin Dashboard. It uses the active class registry and reads all attendance records for each class on the selected calendar date, without limiting the result to one course or section.
- Each class shows recorded entries, present, late, absent and excused totals, plus the attendance rate using the same eligible denominator as attendance reports (present + late + absent; present + late count as attended).
- Section summaries are included within each class. Sections present in attendance records but missing from the active class registry are still represented, rather than silently omitted.
- The report distinguishes a successful day with no attendance records from loading and permission/network errors, and provides retry. Changing the date invalidates the prior result so a slow earlier request cannot overwrite the selected date.
- Added the composite index for `attendance_records(class, dateKey)`. Deploy `firestore.indexes.json` before relying on the new query in production. CI and emulator tests do not prove live Firebase configuration or physical-device rendering.


## Admin dashboard — students outside active classes
- The class-wise student overview now compares the total student document count with the sum of counts for active registered classes.
- Any remaining records are shown in a separate **Students outside active class registry** total, so students assigned to an inactive, removed, misspelled or otherwise unregistered class are not silently omitted from the dashboard's overall accounting.
- The count is also shown when no active classes are configured. Existing per-class section chips continue to include students whose section is not in the active section registry.
- This is an aggregate count only; it does not guess or rewrite legacy class assignments. Admins can use the full Student List to inspect and correct those records.
- The total and per-class counts are separate Firestore aggregate reads and are not a transactional snapshot; concurrent student edits can briefly make the displayed difference stale until refresh.
- Flutter widget tests cover active class totals, the outside-registry count, the no-active-classes case and class-registry retry. Live Firebase data and physical-device behavior remain unverified.


## Admin dashboard — attendance outside active classes
- The date-wise attendance overview now includes a separate **Attendance outside active classes** count for valid attendance records whose class name is not present in the active class registry.
- The count uses the same selected date as the class cards and remains visible when no active classes are configured.
- Records are parsed with the production `AttendanceRecord.tryFromFirestore` parser before counting, so malformed documents are not incorrectly reported as attendance outside the registry.
- The overview continues to show active-class totals and section breakdowns separately; this addition does not rewrite or reassign historical attendance.
- The date query reads attendance documents for that day to classify their class names. Large daily datasets may therefore require a future server-side aggregation strategy.
- Widget tests cover active-class summaries with outside-registry attendance and the no-active-classes case. Live Firebase and physical-device behavior remain unverified.


## Admin dashboard — refresh class-wise student counts
- The Students by class section now has an explicit refresh action so administrators can reload class totals, section totals and the outside-active-class count after student records are added, edited or reassigned.
- Refresh recreates the class-registry subscription and invalidates both aggregate count futures, ensuring the displayed figures are fetched again instead of reusing cached results.
- A widget regression verifies that the refresh action triggers a new registry subscription and reloads both count sources.
- The refresh is a manual on-demand reload; it does not claim that Firestore aggregate count queries are real-time listeners. Live Firebase data and physical-device behavior remain unverified.


## Admin dashboard — refresh date-wise class attendance
- The Daily attendance by class section now provides a manual refresh action.
- Refresh invalidates the selected-date class summaries and outside-active-class attendance count, then recreates the class-registry stream so the full date-wise view is loaded again.
- A widget regression verifies that the class registry, per-class attendance query and outside-class count are all requested again after refresh.
- This is an on-demand refresh, not a real-time listener or a transactional snapshot. Live Firebase data and physical-device behavior remain unverified.


## Admin dashboard — refresh School Overview metrics
- The School overview section now exposes a manual refresh action for the student and teacher aggregate counts.
- Refresh starts a new pair of aggregate reads and displays the loading state while the new values are fetched; read failures continue to show the existing retryable error state rather than zero counts.
- A widget regression verifies that both counts are fetched again and that refreshed values replace the previous values.
- This is a manual refresh, not a real-time listener or a transactional snapshot. Live Firebase data and physical-device behavior remain unverified.

## Admin dashboard — dashboard-wide data refresh
- Added a single **Refresh dashboard data** action to the Admin Dashboard app bar.
- The action broadcasts a refresh signal to School Overview, Students by class, and Daily attendance by class. Each section invalidates its own cached aggregate/future data and recreates its class-registry subscription where applicable.
- Existing section-level refresh and retry actions remain available; the dashboard-wide action does not reset the selected attendance date or change filters/navigation.
- Added widget regressions proving that the shared refresh signal triggers new overview queries, class/section student counts and outside-registry counts, and selected-date attendance summaries and outside-class counts.
- This remains a manual on-demand refresh. It does not make aggregate queries real-time or provide a transactional cross-section snapshot. Live Firebase data and physical-device behavior remain unverified.


## Admin dashboard — student-level daily attendance details
- Each active class card in **Daily attendance by class** can now be expanded to inspect the individual attendance records contributing to that selected date's class totals.
- The expanded rows show student document ID, section, course ID and attendance status; this avoids presenting class totals without a way to inspect their underlying records.
- The detail rows use the same parsed records already loaded for the class summary, so expanding a card does not issue additional Firestore reads.
- Empty classes with no attendance records do not show an empty detail control. This is a read-only view and does not change attendance.
- CI/widget tests cover expanding a class and displaying its student-level statuses. Student names are resolved from school student profiles in the follow-up section below.
- Live Firebase permissions/data and physical-device rendering remain unverified.


## Admin Dashboard student-level attendance names
- The date-wise class attendance detail now resolves distinct school student document IDs to their existing `students/{studentId}` profile names and displays the name in each attendance row.
- Student lookups are batched in groups of at most 30 IDs to respect Firestore `whereIn` limits, rather than issuing one read per attendance record.
- Missing student profiles or blank legacy names fall back to the student ID, so attendance rows remain identifiable. Attendance totals and status calculations continue to use the original attendance records.
- Widget coverage verifies resolved names appear in the expanded class attendance list. CI does not prove deployed Rules, live data completeness, or physical-device behavior.


## Admin attendance student-name lookup fallback
- Student profile names are optional enrichment for the date-wise attendance section. If a batched `students` lookup fails (for example, due to a temporary network or permission error), the source now continues with an empty name map rather than failing the entire attendance load.
- Expanded attendance rows therefore continue to show their stable student document IDs when names cannot be resolved; class totals, section totals and status calculations remain based on attendance records.
- A regression test forces the lookup callback to fail and verifies the attendance summary and student ID remain available.
- This fallback intentionally does not suppress errors from the primary attendance queries or active class registry. CI does not prove live Firebase permissions/data or physical-device behavior.


## Admin Dashboard — outside-active-class attendance details
- The **Attendance outside active classes** card now retains the valid attendance records behind its total and offers an expandable student-level list, matching the detail available for configured classes.
- Rows show the resolved student name when available (otherwise the stable student document ID), class, section, course and status. Student-name lookup remains optional; a failed lookup falls back to IDs and does not hide attendance.
- The same date-scoped attendance read supplies the count and detail rows; expanding the card performs no additional Firestore query. When no active classes are configured, all valid records for the selected date remain inspectable.
- Widget coverage verifies the outside-class card expands and displays student identity and status. Live Firebase permissions/data and physical-device rendering remain unverified.


## Admin Dashboard — teacher account status overview
- School Overview continues to show the total number of teacher profiles and now also shows the active and disabled breakdown.
- Disabled teachers are counted from profiles with `role == teacher` and `accountDisabled == true`; active is calculated as total teacher profiles minus explicitly disabled profiles. This intentionally treats older profiles with no `accountDisabled` field as active, matching the account-status default.
- Refresh and retry reload all three aggregate queries (student total, teacher total and disabled-teacher total).
- Widget coverage verifies the total/active/disabled presentation and the legacy-profile default. Counts are independent aggregate reads, not a transactional snapshot; live Firebase permissions/data and physical-device rendering remain unverified.


## Admin Dashboard — class-wise teacher assignment overview
- Added **Teachers by class** using the active class registry and active `course_assignments` documents.
- Each class shows the number of distinct teacher account IDs with at least one active course assignment in that class. Multiple course/section assignments for the same teacher count once within a class.
- Active registered classes with no active assignment are explicitly flagged together and shown with a per-class warning. Assignments for inactive/unregistered classes are not folded into a registered class.
- The section supports its own refresh, the dashboard-wide refresh signal, and retry after class-registry or assignment-read errors. Assignment counts are fetched on demand rather than presented as a real-time aggregate.
- This counts active assignment records, not necessarily enabled teacher accounts: if an assigned teacher account is disabled, the assignment still contributes until it is deactivated or reassigned. Counts are not a transactional snapshot. Live Firestore Rules/data and physical-device rendering remain unverified.


## Admin Dashboard — school-wide student and attendance statistics
- Added a date-selectable **Student & attendance statistics** section with total registered students, distinct students with active enrollments, distinct students with at least one pending enrollment attendance entry, and overall pending entry count.
- Class and section summaries show registered student headcounts, distinct actively enrolled students, expected active enrollment entries, recorded entries, pending entries, status totals (present/absent/late/excused), attendance completion percentage, and recorded-session attendance rate.
- Pending attendance is derived by comparing each active enrollment (student + course + class + section) with a valid attendance record for the selected date. A student is counted once in pending-student totals even if multiple course entries are missing. An active enrollment with no matching record is pending, not absent.
- Attendance completion = valid recorded enrollment entries / active enrollment entries. Attendance rate = (present + late) / (present + absent + late) across recorded enrollment entries; excused entries are excluded. These are course-session entry metrics, not a distinct-student daily attendance rate.
- Students with no active course enrollment remain in registered student totals and are not treated as absent or pending. Attendance records that do not match an active enrollment are excluded from these aggregates.
- Reads student profiles, active enrollments, and selected-date attendance records in parallel; supports class registry updates, date changes, dashboard-wide refresh, local refresh, retry, and stale-request protection.
- Added model and widget regression tests for mixed statuses, missing enrollment attendance, multiple missing entries for one student, unconfigured/empty sections, students without enrollments, and refresh.
- Firestore Rules already permit admin reads of students, enrollments, attendance records, and class registry. Live Firebase data, Firestore indexes/permissions in the deployed project, and physical-device rendering remain unverified.


## Admin student academic progress report
- Expanded the existing Admin → Reports → Student report from attendance-only output into a date-range **Student Progress Report** for one selected student, reached through class and section filters.
- The report combines the student's valid saved assessment marks with attendance history for the same date range. Academic results include total assessments, earned/possible marks, a weighted overall percentage, per-course weighted percentages, and newest-first assessment history with score, maximum, type and date.
- Attendance results retain the existing status totals and attendance-rate definition. Academic and attendance records are exported together in one CSV, with a record-type column so they can be distinguished.
- Marks are loaded through the existing student-scoped `marks_records.studentId` query and filtered to the selected date range in the report; no other students' marks are read. The report surfaces a count-only warning for malformed marks and excludes those records from calculations.
- Weighted percentage is total earned marks divided by total possible marks; it is not an unweighted average of assessment percentages. Per-course percentages use the same weighted calculation. The report does not infer grades, pass/fail status or rank because no school grading policy is configured here.
- Added unit tests for weighted totals, per-course grouping, empty results and chronological assessment ordering. Admin mark reads are permitted by the current Firestore Rules; deployed rules/data and physical-device export behavior still require live verification.


## Admin class timetable and period conflict prevention
- Replaced the Class Schedule placeholder with a weekly timetable editor backed by a new `class_schedules` collection. Administrators can select day, registered class/section, active course, enabled teacher, start/end time and an optional room; saved periods can be deactivated.
- Period times are stored as minutes after midnight. Overlap uses half-open intervals, so periods that touch exactly at a boundary are allowed; periods on different weekdays do not conflict.
- Repository validation rejects overlapping periods for the same class + section, the same teacher across any classes/sections, or the same non-empty room. The repository performs the check before writing and serializes saves per weekday through a transactionally updated day-lock document so concurrent admin saves for the same day are retried and rechecked.
- Firestore Rules restrict timetable and day-lock access to administrators and validate all saved period fields. Added Rules emulator coverage and pure unit tests for class, teacher, room, adjacent-time, different-day, inactive-period and invalid-time cases.
- Room conflicts apply only when a room is supplied; the existing school data model has no room registry. The timetable is weekly and does not model holidays, one-off date overrides, teacher availability, or bell schedules yet.
- CI validates source/tests and Firestore Rules emulator behavior. Live Firebase deployment, production Rules, and physical-device UI still require verification.


## Teacher weekly timetable — implementation in progress
- Added a teacher-facing weekly timetable screen reachable from the Teacher Dashboard. It displays each weekday, the assigned subject name, class/section, period time and optional room, with loading, empty, error and retry states.
- Removed the dashboard's hard-coded sample upcoming classes and replaced them with a direct “My Timetable” entry point.
- Teacher timetable reads use a Firestore query constrained to the authenticated teacher UID. Firestore Rules independently allow active teachers to read only documents whose `teacherId` equals their Auth UID; teachers cannot write timetable periods or read weekday lock documents, and disabled teacher accounts are denied.
- Timetable periods now store the selected subject display name alongside its course ID so teacher views do not need access to the admin-only courses collection.
- Added widget coverage for populated and empty timetable states, plus Rules emulator coverage for own-period reads, cross-teacher denial, unfiltered query denial, write denial and disabled-account denial.
- CI is required before merge. Production Firestore Rules deployment and live teacher-account/device verification remain separate steps.


## Student weekly timetable — implementation in progress
- Added a student-facing weekly timetable reachable from the Student Dashboard. It groups active periods by weekday and displays subject, class/section, period time and optional room, with loading, empty, error and retry states.
- The repository resolves the authenticated Firebase UID through the admin-managed `student_auth_links` mapping, reads only that student's own school record, then subscribes to periods filtered by the record's exact class and section.
- Firestore Rules now permit a student to read only their own linked `students/{studentId}` document and only timetable documents matching that linked record's class and section. Unfiltered timetable queries and cross-class/section reads remain denied. Teachers continue to read only their own assigned periods; only admins can write timetable records or weekday locks.
- Added Rules emulator coverage for linked and unlinked students, own and other class/section records, constrained timetable queries and unfiltered-query denial. Added widget tests for populated, empty and error states.
- Existing students must already have an admin-managed `student_auth_links/{authUid}` mapping. If a student sees the unlinked-account message, an administrator must link the correct school student record first.
- Deploy the updated Firestore Rules before production use. CI and source tests do not verify live Firebase data or physical-device behavior.


## Admin timetable period editing
- Existing active timetable periods now expose an **Edit period** action alongside removal.
- The edit dialog is prefilled with the saved weekday, class/section, course, teacher, start/end time and room. Saving writes to the existing schedule document ID rather than creating a duplicate.
- Edits reuse the repository's validation and weekday transaction/conflict checks, excluding the period being edited from its own collision scan. Conflicts with another period for the same class/section, teacher or room remain blocked; adjacent periods remain allowed.
- If a previously selected class, course or teacher is no longer in the active picker results, the current assignment remains visible as a legacy/current option rather than silently changing it. Existing sections missing from the active registry are likewise preserved while editing.
- CI and source tests are required. This does not verify production Firestore Rules, live timetable records or physical-device interaction.


## Admin timetable — teacher/course assignment validation
- Saving or editing a timetable period now requires an active `course_assignments/{courseId}_{class}_{section}` record whose teacher, course, class and section all match the selected period.
- The repository checks the assignment inside the Firestore transaction before writing. Missing, inactive, reassigned or mismatched assignments are rejected with an actionable message to update Teacher Assignments first.
- Firestore Rules independently enforce the same assignment relationship for admin schedule creates and updates, so a modified client cannot bypass the validation. Existing read permissions for students and teachers are unchanged.
- Rules emulator coverage now seeds a valid assignment and verifies schedule creation succeeds for the matching teacher while mismatched teacher/course and inactive assignment cases are denied.
- Deploy the updated Firestore Rules before production use. Existing timetable periods are not automatically rewritten; this change applies to new saves and edits. Live Firebase deployment and device behavior remain unverified.

## Admin teacher assignment — exclude disabled accounts from picker
- The Enrollment & Teacher Assignments screen now filters teacher profiles with `accountDisabled == true` out of the teacher selector, matching the disabled-account handling in the timetable editor.
- If no enabled teacher accounts remain, the screen explains that an administrator must reactivate or create a teacher account before making an assignment; it no longer offers a disabled account as a selectable teacher.
- This is a client-side picker safeguard. Existing assignment records are not changed, and Firestore Rules enforcement of assignment creation against disabled profiles remains a separate security-hardening task.
- CI and source tests are required; live Firebase data and physical-device behavior remain unverified.

## Firestore Rules — require an enabled teacher for assignments
- `course_assignments` create and update operations now require the referenced `users/{teacherId}` profile to exist, have `role == teacher`, and not have `accountDisabled == true`.
- Legacy teacher profiles without an `accountDisabled` field remain eligible, matching the existing teacher access policy. Missing profiles, student/admin profiles, and disabled teacher profiles are rejected by Rules even when a client bypasses the UI.
- Rules emulator tests cover valid legacy-compatible teacher profiles, disabled teachers, wrong-role profiles, missing profiles, and an assignment update after the teacher is disabled.
- Deploy the updated Firestore Rules before production use. CI tests do not verify the deployed production Rules or live Firebase data.


## Admin timetable — validate active course and class registry
- Creating or editing a timetable period now requires the referenced course to exist and remain active, and the class registry entry to exist and remain active with the selected section still registered.
- The repository reads the assignment, course and class-registry documents in the same transaction before writing; it returns a clear validation message when a course/class/section is unavailable.
- Firestore Rules independently enforce the same active-course and active-class/registered-section constraints for schedule writes, so direct or modified clients cannot bypass the checks.
- Rules emulator regression coverage includes inactive courses, inactive classes and unregistered sections while retaining a successful active configuration case.
- Existing saved periods are not automatically deleted or migrated when a course/class is later deactivated. This validation applies whenever an admin creates or edits a period. Deploy updated Firestore Rules before production use; CI does not verify live Firebase data or device behavior.


## Admin student deletion — clean up login links and preserve academic history
- Deleting a student registry profile now queries all `student_auth_links` documents that reference that school student ID and deletes those mappings together with the student profile in one Firestore batch. If the batch fails, neither the profile nor its links are partially deleted.
- The admin confirmation explains that linked login access will be disconnected and historical attendance and marks will be retained. The success message reports the same outcome.
- The cleanup includes legacy duplicate mappings. A pathological result of 500 or more mappings is rejected rather than exceeding Firestore's atomic batch write limit.
- Attendance and marks documents are intentionally not cascaded or erased; they remain historical records. This does not delete the Firebase Authentication account itself. CI and live Firestore/device behavior must be checked separately.


## Admin Student List — complete class/section filtering across pages
- The Student List section dropdown now reloads the student query with both the selected class and section instead of filtering only the currently loaded 50-row page in memory.
- The selected section is retained for every subsequent page request, so pagination cannot append students from another section. Changing class clears the section selection and starts a fresh class-scoped query.
- Added the composite `students(class ASC, section ASC, __name__ ASC)` index required by the section-filtered, document-ID-ordered page query. Deploy the updated Firestore indexes before relying on this filter in production.
- Name/roll-number text search remains client-side over currently loaded pages; the footer continues to offer loading additional pages when no loaded records match. Live Firestore index deployment and device behavior remain unverified.


## Admin student class/section transfers and course enrollment consistency
- Saving a student's edited class or section now updates the student profile and all active enrollment records in one Firestore batch, so reports cannot continue treating the student as actively enrolled in the old section.
- A section-only transfer updates the class/section on active enrollment records while preserving enrollment IDs, course IDs and original creation timestamps.
- A class/grade transfer deactivates the student's active enrollments and retains their original class/section as historical context. Administrators must enroll the student in courses for the new class; old-grade courses are not silently carried into the new grade.
- Transfers are rejected before writing if the student has 500 or more active enrollments, avoiding Firestore's 500-write batch limit. Historical inactive enrollment records are not changed.
- The enrollment action now re-reads the student, active course and class registry inside its transaction. A stale student picker cannot enroll a student after a concurrent transfer, and a deactivated/mismatched course or unregistered section is rejected.
- Enrollment creation now writes the required `studentName` and `rollNumber` fields defined by Firestore Rules. Previously the screen omitted these fields, causing otherwise valid enrollment writes to fail Rules validation.
- Rules emulator coverage verifies required enrollment identity fields and allows section transfer/deactivation while retaining historical identity. CI does not verify production Rules deployment, live Firestore data or physical-device behavior.


## Admin student deletion and course enrollment cleanup
- Student deletion now queries both linked login mappings and course enrollments before writing.
- All active course enrollments are deactivated in the same Firestore batch that removes the student's login mappings and student profile. Inactive enrollment documents, marks and attendance remain as historical records.
- The operation checks the combined number of writes, including the student profile deletion, against Firestore's 500-write batch limit and refuses an oversized deletion before changing any records.
- Firestore Rules now require the referenced student profile to exist when creating a new enrollment. This blocks new dangling enrollment documents and prevents re-enrollment after profile deletion; existing enrollment records can still be deactivated while the profile is being removed.
- The Admin confirmation explains that login access is disconnected, active enrollments are closed, and historical records are retained.
- Rules emulator coverage checks that enrollment creation fails without a student profile and that a deleted student's inactive enrollment cannot be reactivated. Production Firestore data and deployed Rules still require deployment/runtime verification.

## Teacher assignment and enrollment consistency audit

The admin enrollment/assignment workflow now validates the full active placement before writing:
- The course must exist, be active, and target the selected class.
- The class registry entry must exist and be active, and the section must be registered.
- The assignment must be the canonical course/class/section assignment and reference an existing enabled teacher profile.
- An active enrollment must match the student's current class and section and must have that active teacher assignment.
- Re-enrollment preserves the original enrollment creation timestamp; existing active enrollments are not duplicated.
- The same checks are applied in the admin screen, `CourseRepository`, and Firestore Rules so a stale UI or direct client write cannot bypass the relationship.

Admin assignment updates may deactivate an old assignment even after its teacher is disabled. Re-enabling an assignment requires a valid active course, class, section, and teacher profile. Historical enrollment records can still be deactivated and retained.

**Operational boundary:** these write-time guards prevent new invalid active enrollments and reactivation of invalid placements. They do not automatically migrate pre-existing active enrollment documents when a course/class is later deactivated or a teacher account is disabled. Those existing records require a separate reconciliation/deactivation workflow before claiming the live database is fully clean. No production Firestore data or deployed Rules were inspected by CI.


## Automatic stale enrollment reconciliation

- Cloud Functions watch updates to courses, class registry records, and teacher profiles.
- Deactivating a course, changing its grade level, deactivating a class, removing a section, or disabling a teacher automatically deactivates assignments that no longer point to a valid active configuration.
- Active enrollments attached to each invalidated assignment are also deactivated. Historical enrollment documents and all marks/attendance records are retained.
- Reconciliation is idempotent and retries safely; writes are chunked below Firestore's 500-write batch limit.
- Deploy the updated Cloud Functions for this behavior to run in Firebase. Existing stale records are reconciled when their related course/class/teacher receives a qualifying update; this change does not perform a one-time full-database migration.


## Admin attendance reports — use the active class and section registry
- The attendance report previously accepted free-text class and section values, allowing spelling mistakes or inactive/unregistered placements to produce misleading empty reports.
- Class and section filters now come from the canonical active `school_classes` registry. Changing a class resets its section and invalidates the previous report; registry changes that remove the selected class/section also clear stale results.
- Report generation is disabled until a currently registered active class and section are selected. Registry read failures are shown separately from an empty report result.
- This removes manual class/section entry but retains the optional course ID filter. Live Firestore access and device behavior still require runtime verification.


## Admin student progress reports — active class/section filters
- The student progress report previously derived its class and section dropdown options from existing student records. That could expose a class or section after it had been deactivated or removed from the school registry.
- The report now loads class/section options from the active `school_classes` registry and intersects them with the actual student roster when listing students. Empty active registries and registry/student read failures are reported distinctly.
- Existing student-specific marks, attendance history, date-range filtering, diagnostics, and CSV export remain unchanged. Registry options are refreshed when the report screen loads; live updates while the screen remains open are not yet implemented.


## Automatic stale timetable reconciliation

- Added a Firestore Cloud Function trigger for canonical course/class/section teacher-assignment changes.
- When an assignment is deactivated, its active timetable periods are deactivated. When the assigned teacher changes, periods still naming the previous teacher are deactivated while periods already matching the new teacher remain active.
- Timetable documents are retained as historical records; current teacher and student timetable streams already filter to active periods.
- Reconciliation is idempotent, retries safely, and chunks writes below Firestore's 500-write batch limit.
- Deploy the updated Cloud Functions for this behavior to run in Firebase. Existing stale timetable records are not backfilled until their corresponding assignment is updated; live Firebase and device behavior remain unverified.


## Admin class registry — activate and deactivate classes

- Added explicit activate/deactivate controls to each canonical class in the Admin Classes screen, with a confirmation explaining downstream effects.
- Deactivation removes the class from active pickers and relies on the deployed reconciliation Cloud Functions to close invalid teacher assignments, active enrollments and timetable periods. Marks and attendance history are retained.
- Reactivation restores the class registry entry only. Previously deactivated assignments, enrollments and timetable periods are not silently reactivated; administrators must review and recreate valid placements.
- Legacy class records without the canonical `className` field remain read-only rather than attempting an update that Firestore Rules would reject.
- Production behavior requires the updated Firestore Rules and reconciliation Cloud Functions to be deployed. Live Firebase and physical-device behavior remain unverified.
