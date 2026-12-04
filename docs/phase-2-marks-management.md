# Phase 2 — Marks & Grades data foundation

Introduces Firestore-backed marks records and score validation. Assessment records use canonical IDs studentId_courseId_assessmentId. Repository validates scores and unique student IDs, batches at most 450 entries, and provides student and class assessment streams.

Fields: studentId, courseId, class, section, assessmentId, assessmentTitle, assessmentType, teacherId, score, maxScore, date, createdAt, updatedAt.

Rules constrain marks access to student's own records, admins, or assigned teacher. Teacher writes require active enrollment and assignment. Rules are not deployed by this PR.

## Student marks identity-link correction
- The Student Marks screen resolves the signed-in UID through the admin-managed student_auth_links/{authUid} document before subscribing to marks.
- Missing links are shown as an actionable contact-admin state rather than a misleading empty marks list.
- Firestore Rules authorize a student to read only marks whose school student ID matches that student's own link. Existing accounts must already have a student-auth link created by an administrator.
- Deploy the updated Firestore Rules before relying on this behavior in production; no live Firebase or device test is claimed.

## Stable teacher assessment identity and editing
- Teacher marks entry uses a deterministic date/type/title assessment ID. Re-saving the same assessment updates the existing per-student mark documents.
- Entering the same assessment title, type and date subscribes to its existing class marks and pre-fills each enrolled student's score and the saved maximum score.
- Teachers can correct scores and save against the same assessment ID. The form keeps entered scores after saving.
- If existing marks cannot be read, score editing and saving are disabled so an unknown existing assessment is not overwritten blindly.
- Changing title, type or date resets the score fields and loads records for the newly identified assessment.
- Blank score fields are skipped by the existing partial-entry save contract; entering 0 records a zero score.
- Added unit tests for mapping saved records to student score fields.
- CI tests validate code and rules only; no live Firebase or physical-device behavior is claimed.

## Student Marks request lifecycle
- Student identity lookup is cached for the active signed-in UID instead of creating a new Firestore future on every widget rebuild.
- The student marks stream is cached for the resolved school student ID, avoiding unnecessary resubscriptions when unrelated provider updates rebuild the screen.
- Changing signed-in UID uses a fresh identity lookup and a keyed identity view so the previous account's marks are not displayed during the switch.
- Identity lookup and marks-stream failures now show explicit Retry actions that invalidate only the failed request.
- Added unit tests for future/stream reuse, account switching and explicit retry.
- This reduces redundant client requests; Firestore security rules remain the authority for access. No live Firebase or physical-device test is claimed.

## Preserve assessment creation timestamps on edits
- The marks repository reads the target mark documents before batching a save.
- New mark records receive the current creation timestamp; existing records retain their original Firestore `createdAt` timestamp while `updatedAt` advances.
- Existing records with a missing or invalid `createdAt` fail with a clear format error instead of attempting a write that Firestore Rules will reject.
- Added a Firestore Rules emulator regression test proving assigned teachers can correct a score without changing `createdAt`, and cannot change that immutable field.
- No live Firebase deployment or physical-device test is claimed.
## Keep assessment maximum scores consistent
- A class assessment has one maximum score shared by every student's mark record.
- Before a partial save, the repository checks all existing records for that course, class, section and assessment ID—not only students whose score fields were filled in.
- If saved records already exist, a different maximum score is rejected so omitted students cannot retain an older maximum while edited students receive a new one.
- The Teacher Marks Entry screen locks the maximum-score field after existing marks load and explains why; the repository enforces the same rule independently of the UI.
- Added unit tests for matching maxima, attempted changes, inconsistent legacy records and invalid stored values.
- No live Firebase or physical-device test is claimed.

## Enforce maximum-score immutability in Firestore Rules
- Teacher updates to an existing mark record must preserve its `maxScore`; a client cannot bypass the Teacher Marks Entry lock or repository validation by writing directly to Firestore.
- The rules emulator regression test confirms score corrections remain allowed when the maximum is unchanged, while attempts to change the maximum are denied.
- Firestore Rules deployment is required before this protection applies to the live project. No live Firebase or physical-device test is claimed.

## Preserve assessment identity and authorship on mark corrections
- Teacher updates may correct a student's score and `updatedAt`, but cannot rewrite the saved assessment title, type, date, original teacher ID, maximum score or creation timestamp.
- To change assessment identity details, create a new assessment identity rather than changing metadata on only selected student records.
- Firestore Rules emulator tests cover attempts to alter each protected metadata field while retaining the valid score-correction path.
- Deploy Firestore Rules before relying on this protection in production; no live Firebase or physical-device test is claimed.


## Preserve mark corrections after teacher reassignment
- The immutable `teacherId` on a mark record remains the original author, not the teacher currently assigned to the class.
- New mark records must still identify the signed-in assigned teacher as their author.
- When an assignment is transferred, the newly assigned active teacher can correct existing scores without rewriting the original author; the former teacher loses correction access because the assignment now belongs to someone else.
- Firestore Rules emulator coverage verifies both sides of the reassignment and confirms the original `teacherId` remains unchanged.
- Deploy Firestore Rules before relying on this behavior in production; no live Firebase or physical-device test is claimed.


## Preserve original mark authorship in the repository after reassignment
- When correcting an existing mark, the repository now reuses the record's original `teacherId` rather than writing the currently assigned teacher's UID into the immutable author field.
- New mark records still use the signed-in teacher UID.
- Existing records with a missing or invalid author ID fail closed with a clear format error instead of attempting an update that Firestore Rules will reject.
- Added unit tests for new-record author assignment, preserving the original author after reassignment, and malformed stored authorship.
- No live Firebase or physical-device test is claimed.


## Prevent assessment changes during an in-flight save
- While a teacher's mark batch is being saved, the assessment title, type and date controls are disabled alongside score inputs and the save action.
- This prevents the form identity from changing while a write is in progress, avoiding a success message that appears to apply to a different assessment currently shown on screen.
- The repository write continues using the assessment details captured when Save was pressed; no live Firebase or physical-device test is claimed.


## Validate assessment metadata before saving
- Firestore Rules limit assessment titles to 200 characters and assessment types to 50 characters.
- Teacher Marks Entry now displays matching character limits, and MarksRepository validates the same limits before issuing Firestore reads or writes.
- Oversized metadata now produces a clear local validation error instead of a generic Firestore permission-denied failure.
- Added unit tests for boundary values, blank values and over-limit title/type values.
- The client-side validation mirrors the deployed rules contract but does not replace deploying Firestore Rules; no live Firebase or physical-device test is claimed.


## Guard against truncated assessment ID collisions
- Deterministic assessment IDs retain the legacy 80-character suffix cap. Distinct long titles or types can therefore produce the same ID.
- The teacher form now detects when records returned for an ID have different saved title/type metadata, withholds those scores and disables saving.
- MarksRepository independently checks all records for the assessment ID and rejects a conflicting title/type before any mark writes.
- This is a fail-closed compatibility guard: it prevents existing marks from being displayed as or overwritten by a different long assessment. It does not migrate legacy IDs or change the existing identifier format.
- Added unit tests for matching metadata, title/type collisions and the no-existing-record path. No live Firebase or physical-device test is claimed.

## Stabilize Teacher Marks subscriptions and retry failed lookups
- Teacher Marks now reuses the same Firestore assessment stream for the same course, class, section and assessment ID across widget rebuilds instead of constructing a new stream on every build.
- Stream cache keys include all four assessment scope fields so a different class or section cannot accidentally reuse another class's stream.
- A failed existing-marks lookup now offers an explicit Retry loading marks action that invalidates only that assessment stream and starts a fresh subscription.
- Assessment identity collisions remain a non-retryable validation state; retry is not offered for conflicting saved metadata.
- Added unit tests for stream reuse, query isolation and targeted retry. No live Firebase or physical-device test is claimed.

## Verify corrected marks remain visible to linked students
- Extend the teacher-to-student publishing emulator regression: after the assigned teacher corrects a saved score, the linked student's next query returns the corrected score.
- The test also confirms correction preserves the maximum score, original creation timestamp and original teacher author while updating only the score and update timestamp.
- A different student's query remains denied.
- This verifies Firestore Rules and emulator data visibility, not the Flutter student screen against a live Firebase project; no physical-device test is claimed.


## Show students when a published mark was corrected
- Student Marks now displays a `Corrected: YYYY-MM-DD` indicator when a record's `updatedAt` is later than its original `createdAt`.
- Newly published marks do not show the indicator because their creation and update timestamps match.
- The label uses the student's local date and does not alter the score, percentage or overall calculation.
- Added unit coverage for corrected, newly published and inconsistent older-update timestamp cases.
- The indicator appears when the existing Firestore marks stream emits the corrected record; no live Firebase or physical-device test is claimed.

## Verify the Student Marks correction indicator in the widget
- Student Marks accepts optional injected identity and marks data-source dependencies; production continues to construct its normal Firestore-backed repository when no test dependencies are supplied.
- Widget tests now exercise the rendered screen with streamed mark records, verifying that a corrected mark displays both its current score and correction date, while a newly published mark displays no correction indicator.
- These tests cover Flutter rendering and stream consumption without initializing Firebase; they do not claim a live Firebase or physical-device test.

## Warn students when malformed mark records are omitted
- The student-only marks query now returns valid records together with a count of documents rejected by the tolerant parser.
- Student Marks displays a warning when one or more of the signed-in student's records cannot be parsed; the warning remains visible even if every returned record is invalid, rather than incorrectly showing the ordinary no-marks empty state.
- The warning exposes only a count, not document IDs or record contents. Overall totals are calculated from valid records only and the warning makes that limitation explicit.
- The existing list-only repository stream remains available for callers that do not need diagnostics.
- Added widget coverage for the invalid-only state alongside existing corrected/new mark rendering tests. No live Firebase or physical-device test is claimed.


## Test malformed student-mark diagnostics at the parsing boundary
- Extracted the student-query document-to-result transformation into `StudentMarksResult.fromDocuments`, keeping it independent of Firestore snapshot objects while still using the production `MarkRecord` parser.
- Added unit tests for mixed valid/malformed records, invalid score ranges, all-invalid results, empty query results, newest-first ordering, and immutable returned records.
- The repository now delegates the student-scoped snapshot mapping to this tested transformation. This verifies parsing and counting behavior without claiming a live Firestore query or physical-device test.


## Verify mixed valid and malformed marks in the student screen
- Added a Student Marks widget regression with one valid mark and one rejected record.
- Confirms the invalid-record warning and valid assessment remain visible together, the score is retained, and the overall percentage is calculated from valid records only.
- This is a Flutter widget test using an injected stream; it does not claim a live Firestore or physical-device test.


## Warn teachers when malformed class marks are omitted
- The teacher's class-and-assessment query now returns valid mark records together with a count of documents rejected by the shared tolerant parser.
- Teacher Marks displays a count-only warning while preserving valid student scores and existing assessment editing behavior.
- The warning does not expose malformed document IDs or raw stored data. The repository's existing list-only `watchClassMarks` API remains available for callers that do not need diagnostics.
- Added parser-boundary tests for mixed valid/malformed records, out-of-range scores, all-invalid results, empty assessments, newest-first ordering and immutable returned records. Updated the teacher stream-cache tests for the diagnostics result.
- No live Firebase or physical-device test is claimed.


## Teacher Marks malformed-record warning UI tests
- Added injectable teacher identity, class-roster stream and marks data source seams to `TeacherMarksScreen`, allowing widget tests to exercise the real screen without initializing Firebase.
- Added widget coverage for mixed valid/malformed results (warning plus retained student score), clean results (no warning), and all-invalid results (warning count remains visible).
- The production defaults still use the authenticated teacher, assigned roster repository and Firestore-backed marks repository.


## Retry Teacher Marks when the assigned roster stream fails
- A roster read failure now shows an explicit **Retry roster** action instead of leaving the Teacher Marks screen in a terminal error state.
- Retrying creates a fresh subscription for the same assigned course, class and section; the original roster scope is preserved.
- Added a widget regression that forces the first roster stream to fail, retries, and verifies that the student roster renders after the replacement stream emits data.
- This covers the Flutter retry state with injected streams; it does not verify deployed Firestore permissions, live Firebase data, or physical-device behavior.
