const { HttpsError } = require("firebase-functions/v2/https");

function requiredId(value, field) {
  if (typeof value !== "string" || !value.trim() ||
      value.trim().length > 128 || value.includes("/")) {
    throw new HttpsError("invalid-argument", `A valid ${field} is required.`);
  }
  return value.trim();
}

function getAssignedStudentParentContactHandler({ firestore }) {
  return async (request) => {
    const teacherId = request.auth && request.auth.uid;
    if (!teacherId) {
      throw new HttpsError("unauthenticated", "Sign in with an active teacher account.");
    }

    const data = request.data;
    if (!data || typeof data !== "object" || Array.isArray(data) ||
        Object.keys(data).some((key) =>
          !["studentId", "courseId", "className", "section"].includes(key))) {
      throw new HttpsError("invalid-argument", "Student and assigned class details are required.");
    }

    const studentId = requiredId(data.studentId, "student ID");
    const courseId = requiredId(data.courseId, "course ID");
    const className = requiredId(data.className, "class name");
    const section = requiredId(data.section, "section");

    const teacherSnapshot = await firestore.doc(`users/${teacherId}`).get();
    const teacher = teacherSnapshot.exists ? teacherSnapshot.data() : null;
    if (!teacher || teacher.role !== "teacher" || teacher.accountDisabled === true) {
      throw new HttpsError("permission-denied", "An active teacher account is required.");
    }

    const assignmentId = `${courseId}_${className}_${section}`;
    const assignmentSnapshot = await firestore.doc(`course_assignments/${assignmentId}`).get();
    const assignment = assignmentSnapshot.exists ? assignmentSnapshot.data() : null;
    if (!assignment || assignment.active !== true ||
        assignment.teacherId !== teacherId ||
        assignment.courseId !== courseId ||
        assignment.class !== className ||
        assignment.section !== section) {
      throw new HttpsError("permission-denied", "You are not assigned to this class and section.");
    }

    const enrollmentSnapshot = await firestore.collection("enrollments")
      .where("studentId", "==", studentId)
      .where("courseId", "==", courseId)
      .where("class", "==", className)
      .where("section", "==", section)
      .where("active", "==", true)
      .limit(1)
      .get();
    if (enrollmentSnapshot.empty) {
      throw new HttpsError("permission-denied", "This student is not actively enrolled in your assigned class.");
    }

    const studentSnapshot = await firestore.doc(`students/${studentId}`).get();
    if (!studentSnapshot.exists) {
      throw new HttpsError("not-found", "The student profile was not found.");
    }
    const additionalData = studentSnapshot.data()?.additionalData;
    const rawPhone = additionalData && typeof additionalData === "object"
      ? additionalData.phone : null;
    const phone = typeof rawPhone === "string" ? rawPhone.trim() : "";
    return { phone: phone.length > 0 && phone.length <= 40 ? phone : null };
  };
}

module.exports = { getAssignedStudentParentContactHandler };
