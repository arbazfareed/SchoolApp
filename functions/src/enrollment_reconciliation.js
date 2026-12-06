/**
 * Reconcile active assignments and enrollments after a course, class/section,
 * or teacher becomes unavailable. Historical records are retained; only the
 * active flags are changed. Safe to retry because inactive records are skipped.
 */
async function reconcileInvalidAssignments({ firestore, kind, documentId }) {
  const collection = firestore.collection("course_assignments");
  let query = collection;
  if (kind === "course") query = query.where("courseId", "==", documentId);
  else if (kind === "class") query = query.where("class", "==", documentId);
  else if (kind === "teacher") query = query.where("teacherId", "==", documentId);
  else throw new Error("Unsupported reconciliation kind.");

  const snapshot = await query.get();
  const writes = [];
  let assignmentsDeactivated = 0;
  let enrollmentsDeactivated = 0;

  for (const assignmentDoc of snapshot.docs) {
    const assignment = assignmentDoc.data();
    if (assignment.active !== true) continue;
    const [courseSnap, classSnap, teacherSnap] = await Promise.all([
      firestore.doc(`courses/${assignment.courseId}`).get(),
      firestore.doc(`school_classes/${assignment.class}`).get(),
      firestore.doc(`users/${assignment.teacherId}`).get(),
    ]);
    const course = courseSnap.exists ? courseSnap.data() : null;
    const schoolClass = classSnap.exists ? classSnap.data() : null;
    const teacher = teacherSnap.exists ? teacherSnap.data() : null;
    const sections = schoolClass && Array.isArray(schoolClass.sections)
      ? schoolClass.sections : [];
    const valid = course && course.active === true &&
      course.gradeLevel === assignment.class &&
      schoolClass && schoolClass.active === true &&
      sections.includes(assignment.section) &&
      teacher && teacher.role === "teacher" &&
      teacher.accountDisabled !== true;
    if (valid) continue;

    writes.push({ ref: assignmentDoc.ref, data: { active: false } });
    assignmentsDeactivated += 1;
    const enrollmentSnapshot = await firestore.collection("enrollments")
      .where("courseId", "==", assignment.courseId)
      .where("class", "==", assignment.class)
      .where("section", "==", assignment.section)
      .where("active", "==", true).get();
    for (const enrollmentDoc of enrollmentSnapshot.docs) {
      writes.push({ ref: enrollmentDoc.ref, data: { active: false } });
      enrollmentsDeactivated += 1;
    }
  }

  // Stay below Firestore's 500-write batch ceiling.
  for (let offset = 0; offset < writes.length; offset += 450) {
    const batch = firestore.batch();
    for (const write of writes.slice(offset, offset + 450)) {
      batch.update(write.ref, write.data);
    }
    await batch.commit();
  }
  return { assignmentsDeactivated, enrollmentsDeactivated };
}

function shouldReconcileCourse(before, after) {
  return (before.active === true && after.active !== true) ||
    before.gradeLevel !== after.gradeLevel;
}

function shouldReconcileClass(before, after) {
  const oldSections = Array.isArray(before.sections) ? before.sections : [];
  const newSections = Array.isArray(after.sections) ? after.sections : [];
  return (before.active === true && after.active !== true) ||
    oldSections.some((section) => !newSections.includes(section));
}

function shouldReconcileTeacher(before, after) {
  return before.accountDisabled !== true && after.accountDisabled === true;
}

module.exports = {
  reconcileInvalidAssignments,
  shouldReconcileCourse,
  shouldReconcileClass,
  shouldReconcileTeacher,
};
