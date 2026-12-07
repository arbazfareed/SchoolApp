/**
 * Deactivate timetable periods that no longer match their canonical active
 * course/class/section/teacher assignment. Period documents are retained as
 * history; only active periods are hidden from current timetables.
 */
async function reconcileSchedulesForAssignment({ firestore, assignment }) {
  const snapshot = await firestore.collection("class_schedules")
    .where("courseId", "==", assignment.courseId)
    .where("class", "==", assignment.class)
    .where("section", "==", assignment.section)
    .get();

  const stale = snapshot.docs.filter((doc) => {
    const period = doc.data();
    if (period.active !== true) return false;
    return assignment.active !== true ||
      period.teacherId !== assignment.teacherId;
  });

  for (let offset = 0; offset < stale.length; offset += 450) {
    const batch = firestore.batch();
    for (const doc of stale.slice(offset, offset + 450)) {
      batch.update(doc.ref, { active: false });
    }
    await batch.commit();
  }
  return stale.length;
}

module.exports = { reconcileSchedulesForAssignment };
