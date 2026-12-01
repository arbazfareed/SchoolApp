# Phase 2 — Marks & Grades data foundation

Introduces Firestore-backed marks records and score validation. Assessment records use canonical IDs studentId_courseId_assessmentId. Repository validates scores and unique student IDs, batches at most 450 entries, and provides student and class assessment streams.

Fields: studentId, courseId, class, section, assessmentId, assessmentTitle, assessmentType, teacherId, score, maxScore, date, createdAt, updatedAt.

Rules constrain marks access to student's own records, admins, or assigned teacher. Teacher writes require active enrollment and assignment. Rules are not deployed by this PR.
