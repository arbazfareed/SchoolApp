const { onCall } = require("firebase-functions/v2/https");
const { onDocumentUpdated } = require("firebase-functions/v2/firestore");
const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");
const { createTeacherAccountHandler } = require("./src/teacher_accounts");
const {
  updateTeacherProfileHandler,
  setTeacherAccountDisabledHandler,
} = require("./src/teacher_management");
const { reconcileSchedulesForAssignment } = require("./src/schedule_reconciliation");
const { getAssignedStudentContactPhoneHandler } = require("./src/teacher_student_contact");
const {
  reconcileInvalidAssignments,
  shouldReconcileCourse,
  shouldReconcileClass,
  shouldReconcileTeacher,
} = require("./src/enrollment_reconciliation");

initializeApp();

const auth = getAuth();
const firestore = getFirestore();

exports.createTeacherAccount = onCall(
  { region: "us-central1" },
  createTeacherAccountHandler({
    auth,
    firestore,
    serverTimestamp: () => FieldValue.serverTimestamp(),
  }),
);

exports.updateTeacherProfile = onCall(
  { region: "us-central1" },
  updateTeacherProfileHandler({ auth, firestore }),
);

exports.setTeacherAccountDisabled = onCall(
  { region: "us-central1" },
  setTeacherAccountDisabledHandler({
    auth,
    firestore,
    serverTimestamp: () => FieldValue.serverTimestamp(),
  }),
);


exports.getAssignedStudentContactPhone = onCall(
  { region: "us-central1" },
  getAssignedStudentContactPhoneHandler({ firestore }),
);


// Keep current teaching assignments and active enrollments consistent when
// an administrator deactivates a course/class/section or disables a teacher.
exports.reconcileCourseDeactivation = onDocumentUpdated(
  { document: "courses/{courseId}", region: "us-central1", retry: true },
  async (event) => {
    const before = event.data.before.data();
    const after = event.data.after.data();
    if (!shouldReconcileCourse(before, after)) return null;
    return reconcileInvalidAssignments({
      firestore, kind: "course", documentId: event.params.courseId,
    });
  },
);

exports.reconcileClassDeactivation = onDocumentUpdated(
  { document: "school_classes/{classId}", region: "us-central1", retry: true },
  async (event) => {
    const before = event.data.before.data();
    const after = event.data.after.data();
    if (!shouldReconcileClass(before, after)) return null;
    return reconcileInvalidAssignments({
      firestore, kind: "class", documentId: event.params.classId,
    });
  },
);

exports.reconcileTeacherDeactivation = onDocumentUpdated(
  { document: "users/{userId}", region: "us-central1", retry: true },
  async (event) => {
    const before = event.data.before.data();
    const after = event.data.after.data();
    if (after.role !== "teacher" || !shouldReconcileTeacher(before, after)) return null;
    return reconcileInvalidAssignments({
      firestore, kind: "teacher", documentId: event.params.userId,
    });
  },
);


// Close obsolete timetable periods whenever their canonical assignment is
// deactivated or reassigned. The event snapshot is authoritative for this
// transition, so a rapid later reactivation cannot preserve the old teacher's
// periods.
exports.reconcileAssignmentTimetable = onDocumentUpdated(
  { document: "course_assignments/{assignmentId}", region: "us-central1", retry: true },
  async (event) => {
    const before = event.data.before.data();
    const after = event.data.after.data();
    const becameInactive = before.active === true && after.active !== true;
    const teacherChanged = before.teacherId !== after.teacherId;
    if (!becameInactive && !teacherChanged) return null;
    return reconcileSchedulesForAssignment({ firestore, assignment: after });
  },
);
