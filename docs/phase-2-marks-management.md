# Phase 2 — Marks & Grades data foundation

Introduces Firestore-backed marks records and score validation. Assessment records use canonical IDs studentId_courseId_assessmentId. Repository validates scores and unique student IDs, batches at most 450 entries, and provides student and class assessment streams.

Fields: studentId, courseId, class, section, assessmentId, assessmentTitle, assessmentType, teacherId, score, maxScore, date, createdAt, updatedAt.

Rules constrain marks access to student's own records, admins, or assigned teacher. Teacher writes require active enrollment and assignment. Rules are not deployed by this PR.


## Student marks identity-link correction
- The Student Marks screen previously queried `marks_records.studentId` using the Firebase Auth UID. Mark records use the school student document ID, which is not guaranteed to equal that UID (the same identity distinction already handled by Student Attendance).
- The screen now resolves the signed-in UID through the admin-managed `student_auth_links/{authUid}` document before subscribing to marks. Missing links are shown as an actionable contact-admin state rather than a misleading empty marks list.
- Firestore Rules now authorize a student to read only marks whose school student ID matches that student's own link. Admin and assigned active teacher access remain unchanged.
- Added emulator coverage for linked student access, unrelated student denial, and unlinked student denial.
- Existing student accounts must already have their student-auth link created by an administrator. Deploy the updated Firestore Rules before relying on this behavior in production; no live Firebase or device test is claimed.
\n\n## Stable teacher assessment identity\n- Teacher marks entry previously generated a new timestamp-based assessment ID on every save. Retrying a save or correcting scores under the same assessment title/date created a second assessment rather than updating the existing mark documents.\n- Added a deterministic date/type/title assessment identifier and unit tests for repeat-save stability, normalization, separation by date/type, empty values and the Firestore rule length limit.\n- The stable ID makes retries idempotent for the same assessment identity. It does not load existing marks into the form; teachers still enter scores they intend to save.\n