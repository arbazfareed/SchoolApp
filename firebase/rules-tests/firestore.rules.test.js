const { initializeTestEnvironment, assertSucceeds, assertFails } = require("@firebase/rules-unit-testing");
const { doc, getDoc, setDoc, updateDoc, deleteDoc, writeBatch, collection, getDocs, query, where, orderBy, limit, startAfter, documentId } = require("firebase/firestore");
const assert = require("node:assert/strict");
const fs = require("fs");
const path = require("path");

let testEnv;
const projectId = "schoolapp-42aa5-rules-test";

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId,
    firestore: { rules: fs.readFileSync(path.resolve(__dirname, "../../firestore.rules"), "utf8") }
  });
});
afterAll(async () => { if (testEnv) await testEnv.cleanup(); });
beforeEach(async () => { await testEnv.clearFirestore(); });

function validStudentPayload(overrides = {}) { return { fullName: "Student One", email: "", rollNumber: "001", class: "Grade 1", section: "A", attendancePercent: 0, additionalData: { fatherName: "Parent", dateOfBirth: "", address: "", phone: "" }, createdAt: new Date(), lastUpdated: null, ...overrides }; }

async function seedAdmin() {
  await testEnv.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "users/admin"), { role: "admin", email: "admin@example.com" });
  });
}
async function seedUser(uid, role = "student") {
  await testEnv.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "users", uid), { role, fullName: uid, email: uid+"@example.com", createdAt: new Date() });
  });
}

test("homework assignments are writable only by their assigned active teacher", async () => {
  await seedAdmin();
  await seedUser("teacher1", "teacher");
  await seedUser("teacher2", "teacher");
  await seedUser("student1", "student");
  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db, "student_auth_links/student1"), {
      studentId: "school-student-1", linkedAt: new Date(), linkedBy: "admin"
    });
    await setDoc(doc(db, "students/school-student-1"), validStudentPayload({
      class: "Grade 7", section: "A"
    }));
    await setDoc(doc(db, "students/school-student-2"), validStudentPayload({
      class: "Grade 8", section: "B"
    }));
  });

  const now = new Date("2026-12-09T08:00:00.000Z");
  const validHomework = {
    teacherId: "teacher1",
    courseId: "math",
    class: "Grade 7",
    section: "A",
    title: "Fractions practice",
    instructions: "Complete questions 1–10.",
    dueAt: new Date("2026-12-12T08:00:00.000Z"),
    isPublished: true,
    createdAt: now,
    updatedAt: now
  };

  await testEnv.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "course_assignments/math_Grade 7_A"), {
      teacherId: "teacher1", courseId: "math", class: "Grade 7",
      section: "A", active: true, createdAt: now
    });
  });

  const teacherDb = testEnv.authenticatedContext("teacher1", {
    email: "teacher1@example.com"
  }).firestore();
  const otherTeacherDb = testEnv.authenticatedContext("teacher2", {
    email: "teacher2@example.com"
  }).firestore();
  const studentDb = testEnv.authenticatedContext("student1", {
    email: "student1@example.com"
  }).firestore();
  const adminDb = testEnv.authenticatedContext("admin", {
    email: "admin@example.com"
  }).firestore();

  const homeworkRef = doc(teacherDb, "homework_assignments", "homework-1");
  await assertSucceeds(setDoc(homeworkRef, validHomework));
  await assertSucceeds(updateDoc(homeworkRef, {
    title: "Fractions practice - revised",
    updatedAt: new Date("2026-12-09T09:00:00.000Z")
  }));
  // The owning active teacher may save a published item as a draft and
  // publish it again without changing its immutable class or ownership.
  await assertSucceeds(updateDoc(homeworkRef, {
    isPublished: false,
    updatedAt: new Date("2026-12-09T09:10:00.000Z")
  }));
  await assertSucceeds(updateDoc(homeworkRef, {
    isPublished: true,
    updatedAt: new Date("2026-12-09T09:20:00.000Z")
  }));
  await assertFails(updateDoc(doc(otherTeacherDb, "homework_assignments/homework-1"), {
    isPublished: false,
    updatedAt: new Date("2026-12-09T09:30:00.000Z")
  }));
  await assertFails(updateDoc(homeworkRef, {
    teacherId: "teacher2",
    updatedAt: new Date("2026-12-09T09:30:00.000Z")
  }));
  await assertFails(setDoc(doc(otherTeacherDb, "homework_assignments", "forged"), {
    ...validHomework, teacherId: "teacher2"
  }));
  await assertFails(setDoc(doc(teacherDb, "homework_assignments", "wrong-class"), {
    ...validHomework, class: "Grade 8"
  }));
  await assertFails(setDoc(doc(teacherDb, "homework_assignments", "oversized"), {
    ...validHomework, instructions: "x".repeat(5001)
  }));
  await assertSucceeds(getDoc(doc(studentDb, "homework_assignments", "homework-1")));
  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db, "homework_assignments/draft-homework"), {
      ...validHomework, isPublished: false
    });
    await setDoc(doc(db, "homework_assignments/other-class-homework"), {
      ...validHomework, class: "Grade 8", section: "B"
    });
  });
  await assertFails(getDoc(doc(studentDb, "homework_assignments", "draft-homework")));
  await assertFails(getDoc(doc(studentDb, "homework_assignments", "other-class-homework")));
  await assertSucceeds(getDocs(query(
    collection(studentDb, "homework_assignments"),
    where("class", "==", "Grade 7"),
    where("section", "==", "A"),
    where("isPublished", "==", true)
  )));
  await assertSucceeds(getDoc(doc(adminDb, "homework_assignments", "homework-1")));
  await assertFails(deleteDoc(homeworkRef));
  await assertSucceeds(deleteDoc(doc(adminDb, "homework_assignments", "homework-1")));
});

test("unauthenticated users cannot read profiles or student records", async () => {
  await seedUser("student1");
  await testEnv.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "students/student1"), validStudentPayload());
  });
  const db = testEnv.unauthenticatedContext().firestore();
  await assertFails(getDoc(doc(db, "users/student1")));
  await assertFails(getDoc(doc(db, "students/student1")));
});

test("users can read their own profile but not another profile", async () => {
  await seedUser("student1"); await seedUser("student2");
  const db = testEnv.authenticatedContext("student1", { email: "student1@example.com" }).firestore();
  await assertSucceeds(getDoc(doc(db, "users/student1")));
  await assertFails(getDoc(doc(db, "users/student2")));
});

test("self-registration allows only student with matching email and UID", async () => {
  const db = testEnv.authenticatedContext("newstudent", { email: "newstudent@example.com" }).firestore();
  const profile = { fullName: "New Student", email: "newstudent@example.com", role: "student", createdAt: new Date() };
  await assertSucceeds(setDoc(doc(db, "users/newstudent"), profile));
  const badRoleDb = testEnv.authenticatedContext("badrole", { email: "badrole@example.com" }).firestore();
  await assertFails(setDoc(doc(badRoleDb, "users/badrole"), { ...profile, email: "badrole@example.com", role: "admin" }));
  const teacherDb = testEnv.authenticatedContext("newteacher", { email: "newteacher@example.com" }).firestore();
  await assertFails(setDoc(doc(teacherDb, "users/newteacher"), { ...profile, email: "newteacher@example.com", role: "teacher" }));
});

test("student records are admin-only except linked student self lookup", async () => {
  await seedAdmin(); await seedUser("teacher1", "teacher");
  const adminDb = testEnv.authenticatedContext("admin").firestore();
  const teacherDb = testEnv.authenticatedContext("teacher1", { email: "teacher1@example.com" }).firestore();
  await assertSucceeds(setDoc(doc(adminDb, "students/s1"), validStudentPayload()));
  await assertFails(getDoc(doc(teacherDb, "students/s1")));
  await assertFails(setDoc(doc(teacherDb, "students/s2"), validStudentPayload()));
});

test("non-admin cannot promote themselves or change protected profile fields", async () => {
  await seedUser("student1");
  const db = testEnv.authenticatedContext("student1", { email: "student1@example.com" }).firestore();
  await assertFails(updateDoc(doc(db, "users/student1"), { role: "admin" }));
  await assertFails(updateDoc(doc(db, "users/student1"), { email: "other@example.com" }));
  await assertSucceeds(updateDoc(doc(db, "users/student1"), { fullName: "Updated" }));
});

test("announcements: admin writes, audience-scoped reads, inactive blocked", async () => {
  await seedAdmin(); await seedUser("student1"); await seedUser("teacher1", "teacher");
  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db, "announcements/a1"), { title: "All", message: "Hello", audience: "all", isActive: true });
    await setDoc(doc(db, "announcements/t1"), { title: "Teacher", message: "Hello", audience: "teachers", isActive: true });
    await setDoc(doc(db, "announcements/off"), { title: "Off", message: "Hello", audience: "all", isActive: false });
  });
  const studentContext = testEnv.authenticatedContext("student1", { email: "student1@example.com" });
  const teacherContext = testEnv.authenticatedContext("teacher1", { email: "teacher1@example.com" });
  const adminContext = testEnv.authenticatedContext("admin");
  const studentDb = studentContext.firestore();
  const teacherDb = teacherContext.firestore();
  const adminDb = adminContext.firestore();
  await assertSucceeds(setDoc(doc(adminDb, "announcements/new"), { title: "New", message: "M", audience: "all", isUrgent: false, authorId: "admin", authorName: "Admin", createdAt: new Date(), isActive: true }));
  await assertSucceeds(getDoc(doc(studentDb, "announcements/a1")));
  await assertFails(getDoc(doc(studentDb, "announcements/t1")));
  await assertFails(getDoc(doc(studentDb, "announcements/off")));
  await assertSucceeds(getDoc(doc(teacherDb, "announcements/t1")));
  await assertFails(setDoc(doc(studentDb, "announcements/unauthorized"), { title: "X", message: "Y", audience: "all", isActive: true }));
});

test("teacher announcement queries must include only all and teachers audiences", async () => {
  await seedAdmin();
  await seedUser("teacher1", "teacher");
  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    const createdAt = new Date("2026-12-01T08:00:00.000Z");
    for (const [id, audience] of [
      ["all-notice", "all"],
      ["teacher-notice", "teachers"],
      ["student-notice", "students"],
      ["parent-notice", "parents"]
    ]) {
      await setDoc(doc(db, "announcements", id), {
        title: id, message: "School notice", audience, isUrgent: false,
        authorId: "admin", authorName: "Admin", createdAt, isActive: true
      });
    }
  });

  const teacherDb = testEnv.authenticatedContext("teacher1", {
    email: "teacher1@example.com"
  }).firestore();

  // The application query mirrors the teacher's permitted audience scope.
  const visible = await assertSucceeds(getDocs(query(
    collection(teacherDb, "announcements"),
    where("isActive", "==", true),
    where("audience", "in", ["teachers", "all"]),
    orderBy("createdAt", "desc"),
    limit(5)
  )));
  expect(visible.docs.map(snapshot => snapshot.data().audience).sort())
    .toEqual(["all", "teachers"]);

  // A broad active-only query cannot prove that every result is readable.
  await assertFails(getDocs(query(
    collection(teacherDb, "announcements"),
    where("isActive", "==", true),
    orderBy("createdAt", "desc"),
    limit(5)
  )));
});

test("announcements: admin can soft-delete without changing immutable author metadata", async () => {
  await seedAdmin();
  await seedUser("student1");
  await testEnv.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "announcements/soft-delete"), {
      title: "Notice", message: "Hello", audience: "all", isUrgent: false,
      authorId: "admin", authorName: "Admin", createdAt: new Date(),
      isActive: true, updatedAt: null, additionalData: null
    });
  });

  const adminDb = testEnv.authenticatedContext("admin", { email: "admin@example.com" }).firestore();
  const studentDb = testEnv.authenticatedContext("student1", { email: "student1@example.com" }).firestore();

  await assertSucceeds(updateDoc(doc(adminDb, "announcements/soft-delete"), {
    isActive: false,
    updatedAt: new Date()
  }));
  await assertFails(updateDoc(doc(studentDb, "announcements/soft-delete"), {
    isActive: false,
    updatedAt: new Date()
  }));
});


test("teacher directory queries are admin-only and expose only teacher-role profiles", async () => {
  await seedAdmin();
  await seedUser("teacher1", "teacher");
  await seedUser("teacher2", "teacher");
  await seedUser("student1", "student");

  const adminDb = testEnv.authenticatedContext("admin", { email: "admin@example.com" }).firestore();
  const teacherDb = testEnv.authenticatedContext("teacher1", { email: "teacher1@example.com" }).firestore();

  const teacherQuery = query(collection(adminDb, "users"), where("role", "==", "teacher"));
  const result = await assertSucceeds(getDocs(teacherQuery));
  expect(result.docs.map((snapshot) => snapshot.id).sort()).toEqual(["teacher1", "teacher2"]);

  await assertFails(getDocs(query(collection(teacherDb, "users"), where("role", "==", "teacher"))));
});


test("disabled teachers are blocked from teacher-only data even with an existing auth session", async () => {
  await seedUser("disabledTeacher", "teacher");
  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await updateDoc(doc(db, "users/disabledTeacher"), { accountDisabled: true });
    await setDoc(doc(db, "course_assignments/c1_9_A"), {
      teacherId: "disabledTeacher", courseId: "c1", class: "9", section: "A",
      active: true, createdAt: new Date()
    });
    await setDoc(doc(db, "announcements/teacher-only"), {
      title: "Teacher notice", message: "Hello", audience: "teachers",
      isUrgent: false, authorId: "admin", authorName: "Admin",
      createdAt: new Date(), isActive: true
    });
  });

  const disabledTeacherDb = testEnv.authenticatedContext("disabledTeacher", {
    email: "disabledTeacher@example.com"
  }).firestore();

  // The user can still inspect their own account status, but teacher-only
  // resources are denied until the administrator reactivates the account.
  await assertSucceeds(getDoc(doc(disabledTeacherDb, "users/disabledTeacher")));
  await assertFails(getDoc(doc(disabledTeacherDb, "course_assignments/c1_9_A")));
  await assertFails(getDoc(doc(disabledTeacherDb, "announcements/teacher-only")));
});

test("assigned teachers can correct marks only when createdAt remains immutable", async () => {
  await seedUser("teacher1", "teacher");
  const originalCreatedAt = new Date("2026-10-01T08:00:00.000Z");
  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db, "course_assignments/c1_Grade 5_A"), {
      teacherId: "teacher1", courseId: "c1", class: "Grade 5",
      section: "A", active: true, createdAt: originalCreatedAt
    });
    await setDoc(doc(db, "enrollments/student1_c1"), {
      studentId: "student1", courseId: "c1", class: "Grade 5",
      section: "A", active: true, createdAt: originalCreatedAt,
      studentName: "Student One", rollNumber: "001"
    });
    await setDoc(doc(db, "marks_records/student1_c1_exam-1"), {
      studentId: "student1", courseId: "c1", class: "Grade 5",
      section: "A", assessmentId: "exam-1", assessmentTitle: "Midterm",
      assessmentType: "exam", teacherId: "teacher1", score: 35,
      maxScore: 50, date: originalCreatedAt, createdAt: originalCreatedAt,
      updatedAt: originalCreatedAt
    });
  });

  const teacherDb = testEnv.authenticatedContext("teacher1", {
    email: "teacher1@example.com"
  }).firestore();
  const markRef = doc(teacherDb, "marks_records/student1_c1_exam-1");

  // A correction that retains the original createdAt is authorized.
  await assertSucceeds(updateDoc(markRef, {
    score: 42, updatedAt: new Date("2026-10-02T08:00:00.000Z")
  }));

  // Changing the assessment denominator is denied even if a client bypasses the app UI.
  await assertFails(updateDoc(markRef, {
    maxScore: 60, updatedAt: new Date("2026-10-02T09:00:00.000Z")
  }));

  // Assessment identity and authorship metadata cannot be rewritten on one student's record.
  await assertFails(updateDoc(markRef, {
    assessmentTitle: "Changed title",
    updatedAt: new Date("2026-10-02T09:00:00.000Z")
  }));
  await assertFails(updateDoc(markRef, {
    assessmentType: "quiz",
    updatedAt: new Date("2026-10-02T09:00:00.000Z")
  }));
  await assertFails(updateDoc(markRef, {
    date: new Date("2026-10-05T08:00:00.000Z"),
    updatedAt: new Date("2026-10-02T09:00:00.000Z")
  }));
  await assertFails(updateDoc(markRef, {
    teacherId: "anotherTeacher",
    updatedAt: new Date("2026-10-02T09:00:00.000Z")
  }));

  // Replacing createdAt, as the old repository implementation did, is denied.
  await assertFails(updateDoc(markRef, {
    score: 45, createdAt: new Date("2026-10-03T08:00:00.000Z"),
    updatedAt: new Date("2026-10-03T08:00:00.000Z")
  }));
});

test("new enrollments require an existing student profile and cannot be reopened after deletion", async () => {
  await seedAdmin();
  await seedUser("teacher1", "teacher");
  const adminDb = testEnv.authenticatedContext("admin").firestore();
  await setDoc(doc(adminDb, "courses/math"), {
    name: "Math", code: "MTH", description: "", gradeLevel: "Grade 5",
    active: true, createdAt: new Date(), updatedAt: new Date()
  });
  await setDoc(doc(adminDb, "school_classes/Grade 5"), {
    className: "Grade 5", sections: ["A"], active: true,
    createdAt: new Date(), updatedAt: new Date()
  });
  await setDoc(doc(adminDb, "course_assignments/math_Grade 5_A"), {
    teacherId: "teacher1", courseId: "math", class: "Grade 5",
    section: "A", active: true, createdAt: new Date()
  });
  const enrollmentRef = doc(adminDb, "enrollments/student1_math");
  const enrollment = {
    studentId: "student1",
    courseId: "math",
    class: "Grade 5",
    section: "A",
    active: true,
    createdAt: new Date("2026-12-01T08:00:00.000Z"),
    studentName: "Student One",
    rollNumber: "001"
  };

  // A dangling studentId must never be accepted for a new enrollment.
  await assertFails(setDoc(enrollmentRef, enrollment));
  await testEnv.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "students/student1"), validStudentPayload({ class: "Grade 5" }));
  });
  await assertSucceeds(setDoc(enrollmentRef, enrollment));

  // Deletion closes enrollment access while preserving the historical record.
  await assertSucceeds(updateDoc(enrollmentRef, { active: false }));
  await testEnv.withSecurityRulesDisabled(async context => {
    await deleteDoc(doc(context.firestore(), "students/student1"));
  });
  await assertFails(setDoc(doc(adminDb, "enrollments/student1_science"), {
    ...enrollment,
    courseId: "science"
  }));
  await assertFails(updateDoc(enrollmentRef, { active: true }));
  const retained = await getDoc(enrollmentRef);
  assert.equal(retained.data().active, false);
  assert.equal(retained.data().class, "Grade 5");
});

test("admin enrollment writes require student identity and preserve enrollment history", async () => {
  await seedAdmin();
  await seedUser("teacher1", "teacher");
  const adminDb = testEnv.authenticatedContext("admin").firestore();
  await setDoc(doc(adminDb, "courses/math"), {
    name: "Math", code: "MTH", description: "", gradeLevel: "Grade 5",
    active: true, createdAt: new Date(), updatedAt: new Date()
  });
  await setDoc(doc(adminDb, "school_classes/Grade 5"), {
    className: "Grade 5", sections: ["A", "B"], active: true,
    createdAt: new Date(), updatedAt: new Date()
  });
  for (const section of ["A", "B"]) {
    await setDoc(doc(adminDb, `course_assignments/math_Grade 5_${section}`), {
      teacherId: "teacher1", courseId: "math", class: "Grade 5",
      section, active: true, createdAt: new Date()
    });
  }
  await testEnv.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "students/student1"), validStudentPayload({
      fullName: "Aisha Khan",
      rollNumber: "005",
      class: "Grade 5"
    }));
  });
  const validEnrollment = {
    studentId: "student1",
    courseId: "math",
    class: "Grade 5",
    section: "A",
    active: true,
    createdAt: new Date("2026-12-01T08:00:00.000Z"),
    studentName: "Aisha Khan",
    rollNumber: "005"
  };

  // These identity fields are required by validEnrollment in Firestore Rules.
  await assertSucceeds(setDoc(
    doc(adminDb, "enrollments/student1_math"),
    validEnrollment
  ));
  await assertFails(setDoc(
    doc(adminDb, "enrollments/student2_math"),
    {
      studentId: "student2",
      courseId: "math",
      class: "Grade 5",
      section: "A",
      active: true,
      createdAt: new Date("2026-12-01T08:00:00.000Z")
    }
  ));

  // A second document ID for the same student/course pair must be rejected,
  // even when the payload is otherwise valid. This prevents duplicate active
  // enrollments from being hidden behind non-canonical document IDs.
  await assertFails(setDoc(
    doc(adminDb, "enrollments/duplicate_student1_math"),
    validEnrollment
  ));

  // A canonical enrollment cannot be moved to a different student/course ID.
  await assertFails(updateDoc(
    doc(adminDb, "enrollments/student1_math"),
    { courseId: "science" }
  ));

  // Section transfers may update the active placement without changing the
  // enrollment identity or original creation timestamp.
  const transfer = writeBatch(adminDb);
  transfer.update(doc(adminDb, "students/student1"), { section: "B" });
  transfer.update(doc(adminDb, "enrollments/student1_math"), { section: "B" });
  await assertSucceeds(transfer.commit());

  // A grade transfer deactivates the old enrollment while retaining its
  // original class/section as historical context.
  await assertSucceeds(updateDoc(
    doc(adminDb, "enrollments/student1_math"),
    { active: false }
  ));
  const retained = await getDoc(doc(adminDb, "enrollments/student1_math"));
  assert.equal(retained.data().class, "Grade 5");
  assert.equal(retained.data().section, "B");
  assert.equal(retained.data().active, false);
});

test("active enrollments require a matching active course, class and enabled teacher assignment", async () => {
  await seedAdmin();
  await seedUser("teacher1", "teacher");
  const adminDb = testEnv.authenticatedContext("admin", {
    email: "admin@example.com"
  }).firestore();
  await setDoc(doc(adminDb, "courses/math"), {
    name: "Math", code: "MTH", description: "", gradeLevel: "Grade 5",
    active: true, createdAt: new Date(), updatedAt: new Date()
  });
  await setDoc(doc(adminDb, "school_classes/Grade 5"), {
    className: "Grade 5", sections: ["A"], active: true,
    createdAt: new Date(), updatedAt: new Date()
  });
  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db, "students/student1"), validStudentPayload({
      class: "Grade 5", section: "A"
    }));
    await setDoc(doc(db, "students/student2"), validStudentPayload({
      fullName: "Student Two", rollNumber: "002",
      class: "Grade 5", section: "A"
    }));
  });
  const firstEnrollment = doc(adminDb, "enrollments/student1_math");
  const secondEnrollment = doc(adminDb, "enrollments/student2_math");
  const payload = {
    studentId: "student1", courseId: "math", class: "Grade 5",
    section: "A", active: true, createdAt: new Date(),
    studentName: "Student One", rollNumber: "001"
  };

  // A student cannot be enrolled before the class/course has an assigned teacher.
  await assertFails(setDoc(firstEnrollment, payload));
  await setDoc(doc(adminDb, "course_assignments/math_Grade 5_A"), {
    teacherId: "teacher1", courseId: "math", class: "Grade 5",
    section: "A", active: true, createdAt: new Date()
  });
  await assertSucceeds(setDoc(firstEnrollment, payload));

  await testEnv.withSecurityRulesDisabled(async context => {
    await updateDoc(doc(context.firestore(), "users/teacher1"), {
      accountDisabled: true
    });
  });
  await assertFails(setDoc(secondEnrollment, {
    ...payload, studentId: "student2", studentName: "Student Two",
    rollNumber: "002"
  }));
  // Admins can close a stale assignment even after its teacher is disabled.
  await assertSucceeds(updateDoc(
    doc(adminDb, "course_assignments/math_Grade 5_A"),
    { active: false }
  ));
  await assertFails(updateDoc(firstEnrollment, { active: true }));
});

test("active enrollments reject inactive courses, inactive classes and unregistered sections", async () => {
  await seedAdmin();
  await seedUser("teacher1", "teacher");
  const adminDb = testEnv.authenticatedContext("admin").firestore();

  await setDoc(doc(adminDb, "courses/math"), {
    name: "Math", code: "MTH", description: "", gradeLevel: "Grade 5",
    active: true, createdAt: new Date(), updatedAt: new Date()
  });
  await setDoc(doc(adminDb, "courses/science"), {
    name: "Science", code: "SCI", description: "", gradeLevel: "Grade 5",
    active: false, createdAt: new Date(), updatedAt: new Date()
  });
  await setDoc(doc(adminDb, "school_classes/Grade 5"), {
    className: "Grade 5", sections: ["A"], active: true,
    createdAt: new Date(), updatedAt: new Date()
  });
  await setDoc(doc(adminDb, "course_assignments/math_Grade 5_A"), {
    teacherId: "teacher1", courseId: "math", class: "Grade 5",
    section: "A", active: true, createdAt: new Date()
  });
  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db, "students/student1"), validStudentPayload({
      class: "Grade 5", section: "A"
    }));
    await setDoc(doc(db, "students/student2"), validStudentPayload({
      fullName: "Student Two", rollNumber: "002",
      class: "Grade 5", section: "A"
    }));
    await setDoc(doc(db, "students/student3"), validStudentPayload({
      fullName: "Student Three", rollNumber: "003",
      class: "Grade 5", section: "B"
    }));
  });

  const enrollment = (studentId, courseId, section = "A") => ({
    studentId, courseId, class: "Grade 5", section, active: true,
    createdAt: new Date(), studentName: studentId, rollNumber: studentId
  });

  // Course must remain active at the moment of enrollment.
  await assertFails(setDoc(
    doc(adminDb, "enrollments/student1_science"),
    enrollment("student1", "science")
  ));

  // A registered section is not enough when its class has been deactivated.
  await updateDoc(doc(adminDb, "school_classes/Grade 5"), { active: false });
  await assertFails(setDoc(
    doc(adminDb, "enrollments/student1_math"),
    enrollment("student1", "math")
  ));
  await updateDoc(doc(adminDb, "school_classes/Grade 5"), { active: true });

  // A student profile whose section is no longer registered cannot be enrolled.
  await assertFails(setDoc(
    doc(adminDb, "enrollments/student3_math"),
    enrollment("student3", "math", "B")
  ));

  // Valid records still pass after restoring the class and using its active section.
  await assertSucceeds(setDoc(
    doc(adminDb, "enrollments/student2_math"),
    enrollment("student2", "math")
  ));
});

test("class timetable and weekday lock are admin-only with validated period fields", async () => {
  await seedAdmin();
  await seedUser("teacher1", "teacher");
  await seedUser("teacher2", "teacher");
  const adminDb = testEnv.authenticatedContext("admin", {
    email: "admin@example.com"
  }).firestore();
  const teacherDb = testEnv.authenticatedContext("teacher1", {
    email: "teacher1@example.com"
  }).firestore();
  const studentDb = testEnv.authenticatedContext("student1", {
    email: "student1@example.com"
  }).firestore();

  await setDoc(doc(adminDb, "courses/math"), {
    name: "Mathematics", code: "MTH", description: "", gradeLevel: "Grade 5",
    active: true, createdAt: new Date(), updatedAt: new Date()
  });
  await setDoc(doc(adminDb, "school_classes/Grade 5"), {
    className: "Grade 5", sections: ["A"], active: true,
    createdAt: new Date(), updatedAt: new Date()
  });
  await setDoc(doc(adminDb, "courses/science"), {
    name: "Science", code: "SCI", description: "", gradeLevel: "Grade 5",
    active: true, createdAt: new Date(), updatedAt: new Date()
  });
  const validPeriod = {
    dayOfWeek: 1, class: "Grade 5", section: "A", courseId: "math", courseName: "Mathematics",
    teacherId: "teacher1", startMinute: 540, endMinute: 580,
    room: "Room 2", active: true
  };
  await setDoc(doc(adminDb, "course_assignments/math_Grade 5_A"), {
    teacherId: "teacher1", courseId: "math", class: "Grade 5", section: "A",
    active: true, createdAt: new Date()
  });
  await testEnv.withSecurityRulesDisabled(async context => {
  await setDoc(doc(context.firestore(), "course_assignments/science_Grade 5_A"), {
    teacherId: "teacher2", courseId: "science", class: "Grade 5", section: "A",
    active: false, createdAt: new Date()
  });
  });
  await assertSucceeds(setDoc(doc(adminDb, "class_schedules/period-1"), validPeriod));
  await assertSucceeds(getDoc(doc(adminDb, "class_schedules/period-1")));
  await testEnv.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "class_schedules/period-2"), {
      ...validPeriod, teacherId: "teacher2"
    });
  });
  await assertSucceeds(getDoc(doc(teacherDb, "class_schedules/period-1")));
  await assertFails(getDoc(doc(teacherDb, "class_schedules/period-2")));
  await assertSucceeds(getDocs(query(
    collection(teacherDb, "class_schedules"), where("teacherId", "==", "teacher1")
  )));
  await assertFails(getDocs(collection(teacherDb, "class_schedules")));
  await assertFails(setDoc(doc(teacherDb, "class_schedules/period-3"), validPeriod));
  await assertFails(setDoc(doc(studentDb, "class_schedules/period-3"), validPeriod));

  await seedUser("disabledTeacher", "teacher");
  await testEnv.withSecurityRulesDisabled(async context => {
    await updateDoc(doc(context.firestore(), "users/disabledTeacher"), {
      accountDisabled: true
    });
  });
  const disabledTeacherDb = testEnv.authenticatedContext("disabledTeacher", {
    email: "disabledTeacher@example.com"
  }).firestore();
  await assertFails(getDoc(doc(disabledTeacherDb, "class_schedules/period-1")));
  await assertFails(setDoc(doc(adminDb, "class_schedules/bad-time"), {
    ...validPeriod, startMinute: 600, endMinute: 600
  }));
  await assertFails(setDoc(doc(adminDb, "class_schedules/unassigned-teacher"), {
    ...validPeriod, teacherId: "teacher2"
  }));
  await assertFails(setDoc(doc(adminDb, "class_schedules/unassigned-course"), {
    ...validPeriod, courseId: "science"
  }));
  await assertFails(setDoc(doc(adminDb, "class_schedules/inactive-assignment"), {
    ...validPeriod, teacherId: "teacher2", courseId: "science"
  }));
  await setDoc(doc(adminDb, "courses/inactive-math"), {
    name: "Inactive Math", code: "IM", description: "", gradeLevel: "Grade 5",
    active: false, createdAt: new Date(), updatedAt: new Date()
  });
  await testEnv.withSecurityRulesDisabled(async context => {
  await setDoc(doc(context.firestore(), "course_assignments/inactive-math_Grade 5_A"), {
    teacherId: "teacher1", courseId: "inactive-math", class: "Grade 5",
    section: "A", active: true, createdAt: new Date()
  });
  });
  await assertFails(setDoc(doc(adminDb, "class_schedules/inactive-course"), {
    ...validPeriod, courseId: "inactive-math"
  }));
  await testEnv.withSecurityRulesDisabled(async context => {
  await setDoc(doc(context.firestore(), "course_assignments/math_Grade 5_B"), {
    teacherId: "teacher1", courseId: "math", class: "Grade 5",
    section: "B", active: true, createdAt: new Date()
  });
  });
  await assertFails(setDoc(doc(adminDb, "class_schedules/unregistered-section"), {
    ...validPeriod, section: "B"
  }));
  await setDoc(doc(adminDb, "school_classes/Grade 6"), {
    className: "Grade 6", sections: ["A"], active: false,
    createdAt: new Date(), updatedAt: new Date()
  });
  await testEnv.withSecurityRulesDisabled(async context => {
  await setDoc(doc(context.firestore(), "course_assignments/math_Grade 6_A"), {
    teacherId: "teacher1", courseId: "math", class: "Grade 6",
    section: "A", active: true, createdAt: new Date()
  });
  });
  await assertFails(setDoc(doc(adminDb, "class_schedules/inactive-class"), {
    ...validPeriod, class: "Grade 6"
  }));
  await assertFails(setDoc(doc(adminDb, "class_schedules/extra-field"), {
    ...validPeriod, unexpected: true
  }));

  await assertSucceeds(setDoc(doc(adminDb, "class_schedule_day_locks/weekday_1"), {
    revision: 1
  }));
  await assertFails(setDoc(doc(teacherDb, "class_schedule_day_locks/weekday_1"), {
    revision: 2
  }));
});

test("students can read only their linked class-section timetable", async () => {
  await seedUser("auth-student", "student");
  await seedUser("other-student", "student");
  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db, "student_auth_links/auth-student"), {
      studentId: "school-student-42", linkedAt: new Date(), linkedBy: "admin"
    });
    await setDoc(doc(db, "students/school-student-42"), validStudentPayload({
      class: "Grade 5", section: "A"
    }));
    await setDoc(doc(db, "students/other-school-student"), validStudentPayload({
      class: "Grade 6", section: "B"
    }));
    const period = {
      dayOfWeek: 1, class: "Grade 5", section: "A", courseId: "math",
      courseName: "Mathematics", teacherId: "teacher1", startMinute: 540,
      endMinute: 580, room: "Room 2", active: true
    };
    await setDoc(doc(db, "class_schedules/own-period"), period);
    await setDoc(doc(db, "class_schedules/other-period"), {
      ...period, class: "Grade 6", section: "B"
    });
  });
  const linkedDb = testEnv.authenticatedContext("auth-student").firestore();
  const unlinkedDb = testEnv.authenticatedContext("other-student").firestore();
  await assertSucceeds(getDoc(doc(linkedDb, "students/school-student-42")));
  await assertFails(getDoc(doc(linkedDb, "students/other-school-student")));
  await assertSucceeds(getDoc(doc(linkedDb, "class_schedules/own-period")));
  await assertFails(getDoc(doc(linkedDb, "class_schedules/other-period")));
  await assertSucceeds(getDocs(query(
    collection(linkedDb, "class_schedules"),
    where("class", "==", "Grade 5"), where("section", "==", "A")
  )));
  await assertFails(getDocs(collection(linkedDb, "class_schedules")));
  await assertFails(getDoc(doc(unlinkedDb, "class_schedules/own-period")));
});

test("unknown collection access is denied", async () => {
  const db = testEnv.authenticatedContext("anyuser").firestore();
  await assertFails(getDoc(doc(db, "unlisted/x")));
});

test("announcement writes reject invalid payloads and immutable metadata changes", async () => {
  await seedAdmin();
  const db = testEnv.authenticatedContext("admin", { email: "admin@example.com" }).firestore();
  const valid = {
    title: "Notice", message: "Hello", audience: "all", isUrgent: false,
    authorId: "admin", authorName: "Admin", createdAt: new Date(),
    isActive: true, updatedAt: null, additionalData: null
  };
  await assertSucceeds(setDoc(doc(db, "announcements/valid"), valid));
  await assertFails(setDoc(doc(db, "announcements/empty-title"), { ...valid, title: "" }));
  await assertFails(setDoc(doc(db, "announcements/long-title"), { ...valid, title: "x".repeat(201) }));
  await assertFails(setDoc(doc(db, "announcements/invalid-audience"), { ...valid, audience: "everyone" }));
  await assertFails(setDoc(doc(db, "announcements/not-urgent-bool"), { ...valid, isUrgent: "yes" }));
  await assertFails(setDoc(doc(db, "announcements/wrong-author"), { ...valid, authorId: "other" }));
  await assertFails(setDoc(doc(db, "announcements/inactive-create"), { ...valid, isActive: false }));
  await assertFails(setDoc(doc(db, "announcements/extra-field"), { ...valid, arbitrary: true }));
  await assertFails(updateDoc(doc(db, "announcements/valid"), { authorId: "changed" }));
  await assertFails(updateDoc(doc(db, "announcements/valid"), { createdAt: new Date(0) }));
  await assertFails(updateDoc(doc(db, "announcements/valid"), { unexpected: true }));
  await assertSucceeds(updateDoc(doc(db, "announcements/valid"), { title: "Updated", updatedAt: new Date() }));
});

test("student records enforce field schema, bounds, and immutable createdAt", async () => {
  await seedAdmin(); await seedUser("teacher1", "teacher");
  const adminDb = testEnv.authenticatedContext("admin", { email: "admin@example.com" }).firestore();
  const teacherDb = testEnv.authenticatedContext("teacher1", { email: "teacher1@example.com" }).firestore();
  await assertSucceeds(setDoc(doc(adminDb, "students/valid"), validStudentPayload()));
  await assertFails(setDoc(doc(adminDb, "students/empty-name"), validStudentPayload({ fullName: "" })));
  await assertFails(setDoc(doc(adminDb, "students/long-name"), validStudentPayload({ fullName: "x".repeat(121) })));
  await assertFails(setDoc(doc(adminDb, "students/bad-attendance"), validStudentPayload({ attendancePercent: 101 })));
  await assertFails(setDoc(doc(adminDb, "students/negative-attendance"), validStudentPayload({ attendancePercent: -1 })));
  await assertFails(setDoc(doc(adminDb, "students/extra-field"), validStudentPayload({ unexpected: true })));
  await assertFails(updateDoc(doc(adminDb, "students/valid"), { createdAt: new Date(0) }));
  await assertSucceeds(updateDoc(doc(adminDb, "students/valid"), { fullName: "Updated Student", lastUpdated: new Date() }));
  await assertFails(getDoc(doc(teacherDb, "students/valid")));
  await assertFails(setDoc(doc(teacherDb, "students/nope"), validStudentPayload()));
});

test("courses, enrollments and assignments validate and remain admin-only", async()=>{await seedAdmin();await seedUser("student1");await seedUser("teacher1","teacher");const db=testEnv.authenticatedContext("admin",{email:"admin@example.com"}).firestore();await testEnv.withSecurityRulesDisabled(async context=>{await setDoc(doc(context.firestore(),"students/student1"),validStudentPayload({class:"9"}));});const other=testEnv.authenticatedContext("student1",{email:"student1@example.com"}).firestore();const course={name:"Math",code:"MTH9",description:"",gradeLevel:"9",active:true,createdAt:new Date(),updatedAt:new Date()};await assertSucceeds(setDoc(doc(db,"courses/c1"),course));await assertFails(setDoc(doc(db,"courses/bad"),{...course,extra:true}));await assertFails(getDoc(doc(other,"courses/c1")));await assertSucceeds(setDoc(doc(db,"school_classes/9"),{className:"9",sections:["A"],active:true,createdAt:new Date(),updatedAt:new Date()}));const a={teacherId:"teacher1",courseId:"c1",class:"9",section:"A",active:true,createdAt:new Date()};await assertSucceeds(setDoc(doc(db,"course_assignments/c1_9_A"),a));const e={studentId:"student1",courseId:"c1",class:"9",section:"A",active:true,createdAt:new Date(),studentName:"Student One",rollNumber:"001"};await assertSucceeds(setDoc(doc(db,"enrollments/student1_c1"),e));await assertFails(setDoc(doc(db,"enrollments/bad"),{...e,extra:true}));await assertFails(setDoc(doc(db,"course_assignments/bad"),{...a,extra:true}));await assertFails(getDoc(doc(other,"enrollments/student1_c1")));});

test("course assignments require an existing enabled teacher profile on create and update", async () => {
  await seedAdmin();
  await seedUser("activeTeacher", "teacher");
  await seedUser("disabledTeacher", "teacher");
  await seedUser("student1", "student");
  await testEnv.withSecurityRulesDisabled(async context => {
    await updateDoc(doc(context.firestore(), "users/disabledTeacher"), {
      accountDisabled: true
    });
  });

  const adminDb = testEnv.authenticatedContext("admin", {
    email: "admin@example.com"
  }).firestore();
  await setDoc(doc(adminDb, "courses/math"), {
    name: "Math", code: "MTH", description: "", gradeLevel: "Grade 5",
    active: true, createdAt: new Date(), updatedAt: new Date()
  });
  await setDoc(doc(adminDb, "school_classes/Grade 5"), {
    className: "Grade 5", sections: ["A", "B", "C", "D"], active: true,
    createdAt: new Date(), updatedAt: new Date()
  });
  const base = {
    courseId: "math", class: "Grade 5", section: "A",
    active: true, createdAt: new Date()
  };

  // Existing teacher profiles without accountDisabled remain compatible.
  await assertSucceeds(setDoc(doc(adminDb, "course_assignments/math_Grade 5_A"), {
    ...base, teacherId: "activeTeacher"
  }));
  await assertFails(setDoc(doc(adminDb, "course_assignments/math_Grade 5_B"), {
    ...base, section: "B", teacherId: "disabledTeacher"
  }));
  await assertFails(setDoc(doc(adminDb, "course_assignments/math_Grade 5_C"), {
    ...base, section: "C", teacherId: "student1"
  }));
  await assertFails(setDoc(doc(adminDb, "course_assignments/math_Grade 5_D"), {
    ...base, section: "D", teacherId: "missingTeacher"
  }));

  await testEnv.withSecurityRulesDisabled(async context => {
    await updateDoc(doc(context.firestore(), "users/activeTeacher"), {
      accountDisabled: true
    });
  });
  await assertFails(updateDoc(doc(adminDb, "course_assignments/math_Grade 5_A"), {
    active: true
  }));
});


test("admins can safely reassign and deactivate teacher assignments and enrollments", async () => {
  await seedAdmin();
  await seedUser("teacher1", "teacher");
  await seedUser("teacher2", "teacher");
  await seedUser("student1", "student");
  await seedUser("student2", "student");
  await testEnv.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "students/student1"), validStudentPayload({
      class: "Grade 5", section: "A"
    }));
  });

  const adminDb = testEnv.authenticatedContext("admin", {
    email: "admin@example.com"
  }).firestore();
  const teacherDb = testEnv.authenticatedContext("teacher1").firestore();
  await setDoc(doc(adminDb, "courses/math"), {
    name: "Math", code: "MTH", description: "", gradeLevel: "Grade 5",
    active: true, createdAt: new Date(), updatedAt: new Date()
  });
  await setDoc(doc(adminDb, "school_classes/Grade 5"), {
    className: "Grade 5", sections: ["A"], active: true,
    createdAt: new Date(), updatedAt: new Date()
  });

  const assignmentRef = doc(adminDb, "course_assignments/math_Grade 5_A");
  const originalCreatedAt = new Date("2026-12-01T08:00:00.000Z");
  await assertSucceeds(setDoc(assignmentRef, {
    teacherId: "teacher1", courseId: "math", class: "Grade 5",
    section: "A", active: true, createdAt: originalCreatedAt
  }));
  await assertSucceeds(updateDoc(assignmentRef, {
    teacherId: "teacher2", active: true
  }));
  await assertFails(updateDoc(doc(teacherDb, "course_assignments/math_Grade 5_A"), {
    teacherId: "teacher1"
  }));
  await assertFails(updateDoc(assignmentRef, {
    active: true, teacherId: "missingTeacher"
  }));

  const enrollmentRef = doc(adminDb, "enrollments/student1_math");
  await assertSucceeds(setDoc(enrollmentRef, {
    studentId: "student1", courseId: "math", class: "Grade 5",
    section: "A", active: true, createdAt: originalCreatedAt,
    studentName: "Student One", rollNumber: "001"
  }));

  // Reassignment transfers live roster access without deleting or closing
  // the student's valid enrollment.
  const formerTeacherDb = testEnv.authenticatedContext("teacher1").firestore();
  const currentTeacherDb = testEnv.authenticatedContext("teacher2").firestore();
  await assertFails(getDoc(doc(formerTeacherDb, "enrollments/student1_math")));
  await assertSucceeds(getDoc(doc(currentTeacherDb, "enrollments/student1_math")));
  const retainedEnrollment = await getDoc(enrollmentRef);
  assert.equal(retainedEnrollment.data().active, true);
  assert.equal(retainedEnrollment.data().createdAt.toDate().toISOString(),
    originalCreatedAt.toISOString());

  const studentDb = testEnv.authenticatedContext("student1").firestore();
  const otherStudentDb = testEnv.authenticatedContext("student2").firestore();
  await assertSucceeds(setDoc(doc(adminDb, "student_auth_links/student1"), {
    studentId: "student1", linkedAt: new Date(), linkedBy: "admin"
  }));

  // An active enrollment grants the linked student access to its course.
  await assertSucceeds(getDoc(doc(studentDb, "courses/math")));

  // Deactivation closes teacher roster and student course access, while the
  // linked student may still read the retained historical enrollment record.
  await assertSucceeds(updateDoc(enrollmentRef, { active: false }));
  await assertFails(getDoc(doc(currentTeacherDb, "enrollments/student1_math")));
  await assertFails(getDoc(doc(studentDb, "courses/math")));
  await assertSucceeds(getDoc(doc(studentDb, "enrollments/student1_math")));

  // Reactivation is permitted only while the student, course, class, section
  // and assigned teacher remain valid; course access is restored afterwards.
  await assertSucceeds(updateDoc(enrollmentRef, { active: true }));
  const reactivatedEnrollment = await getDoc(enrollmentRef);
  assert.equal(reactivatedEnrollment.data().active, true);
  assert.equal(reactivatedEnrollment.data().createdAt.toDate().toISOString(),
    originalCreatedAt.toISOString());
  await assertSucceeds(getDoc(doc(studentDb, "courses/math")));
  await assertSucceeds(getDocs(query(
    collection(studentDb, "enrollments"),
    where("studentId", "==", "student1"),
    where("active", "==", true)
  )));
  await assertFails(getDoc(doc(otherStudentDb, "enrollments/student1_math")));
  await assertSucceeds(updateDoc(assignmentRef, { active: false }));
});

test("student course reads require an active course, assignment and teacher", async () => {
  await seedAdmin();
  await seedUser("visibilityStudent", "student");
  await seedUser("visibilityTeacher", "teacher");
  const now = new Date("2026-12-22T08:00:00.000Z");

  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db, "students/visibility-record"), validStudentPayload({
      class: "Grade 5", section: "A"
    }));
    await setDoc(doc(db, "student_auth_links/visibilityStudent"), {
      studentId: "visibility-record", linkedAt: now, linkedBy: "admin"
    });
  });

  const adminDb = testEnv.authenticatedContext("admin").firestore();
  const studentDb = testEnv.authenticatedContext("visibilityStudent").firestore();
  const courseRef = doc(adminDb, "courses/visibility-course");
  const assignmentRef = doc(adminDb, "course_assignments/visibility-course_Grade 5_A");
  await assertSucceeds(setDoc(courseRef, {
    name: "Science", code: "SCI", description: "", gradeLevel: "Grade 5",
    active: true, createdAt: now, updatedAt: now
  }));
  await assertSucceeds(setDoc(doc(adminDb, "school_classes/Grade 5"), {
    className: "Grade 5", sections: ["A"], active: true,
    createdAt: now, updatedAt: now
  }));
  await assertSucceeds(setDoc(assignmentRef, {
    teacherId: "visibilityTeacher", courseId: "visibility-course",
    class: "Grade 5", section: "A", active: true, createdAt: now
  }));
  await assertSucceeds(setDoc(doc(adminDb,
    "enrollments/visibility-record_visibility-course"), {
      studentId: "visibility-record", courseId: "visibility-course",
      class: "Grade 5", section: "A", active: true, createdAt: now,
      studentName: "Visibility Student", rollNumber: "005"
    }));

  await assertSucceeds(getDoc(doc(studentDb, "courses/visibility-course")));

  // A still-active enrollment must not expose a course after its assignment closes.
  await testEnv.withSecurityRulesDisabled(async context => {
    await updateDoc(doc(context.firestore(),
      "course_assignments/visibility-course_Grade 5_A"), { active: false });
  });
  await assertFails(getDoc(doc(studentDb, "courses/visibility-course")));

  // Restoring the assignment is insufficient when the assigned teacher is disabled.
  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await updateDoc(doc(db, "course_assignments/visibility-course_Grade 5_A"), {
      active: true
    });
    await updateDoc(doc(db, "users/visibilityTeacher"), {
      accountDisabled: true
    });
  });
  await assertFails(getDoc(doc(studentDb, "courses/visibility-course")));

  // A removed or inactive class section independently removes student access.
  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await updateDoc(doc(db, "users/visibilityTeacher"), { accountDisabled: false });
    await updateDoc(doc(db, "school_classes/Grade 5"), {
      active: false, updatedAt: new Date("2026-12-22T08:08:00.000Z")
    });
  });
  await assertFails(getDoc(doc(studentDb, "courses/visibility-course")));

  // Course deactivation independently removes student course access.
  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await updateDoc(doc(db, "school_classes/Grade 5"), {
      active: true, updatedAt: new Date("2026-12-22T08:09:00.000Z")
    });
    await updateDoc(doc(db, "courses/visibility-course"), {
      active: false, updatedAt: new Date("2026-12-22T08:10:00.000Z")
    });
  });
  await assertFails(getDoc(doc(studentDb, "courses/visibility-course")));
});

test("assignment documents must use canonical course-class-section IDs", async()=>{await seedAdmin();await seedUser("teacher1","teacher");const db=testEnv.authenticatedContext("admin").firestore();await setDoc(doc(db,"courses/c1"),{name:"Math",code:"MTH",description:"",gradeLevel:"9",active:true,createdAt:new Date(),updatedAt:new Date()});await setDoc(doc(db,"school_classes/9"),{className:"9",sections:["A"],active:true,createdAt:new Date(),updatedAt:new Date()});const a={teacherId:"teacher1",courseId:"c1",class:"9",section:"A",active:true,createdAt:new Date()};await assertSucceeds(setDoc(doc(db,"course_assignments/c1_9_A"),a));await assertFails(setDoc(doc(db,"course_assignments/teacher1_c1_9_A"),a));await assertFails(setDoc(doc(db,"course_assignments/c1_9_B"),{...a,section:"B"}));});
test("class registry is admin-only and schema checked", async()=>{await seedAdmin();const admin=testEnv.authenticatedContext("admin").firestore();const user=testEnv.authenticatedContext("student1").firestore();const c={className:"Grade 9",sections:["A","B"],active:true,createdAt:new Date(),updatedAt:new Date()};await assertSucceeds(setDoc(doc(admin,"school_classes/Grade 9"),c));await assertFails(setDoc(doc(admin,"school_classes/wrong-id"),c));await assertFails(setDoc(doc(admin,"school_classes/bad"),{...c,extra:true}));await assertFails(getDoc(doc(user,"school_classes/Grade 9")));});

test("class registry list reads are admin-only", async () => {
  await seedAdmin();
  await testEnv.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "school_classes/Grade 1"), {
      className: "Grade 1", sections: ["A"], active: true,
      createdAt: new Date(), updatedAt: new Date()
    });
  });
  const adminDb = testEnv.authenticatedContext("admin", {
    email: "admin@example.com"
  }).firestore();
  const studentDb = testEnv.authenticatedContext("student1", {
    email: "student1@example.com"
  }).firestore();

  const result = await assertSucceeds(getDocs(collection(adminDb, "school_classes")));
  expect(result.docs.map(snapshot => snapshot.id)).toEqual(["Grade 1"]);
  await assertFails(getDocs(collection(studentDb, "school_classes")));
});


test("admin teacher directory supports bounded cursor pagination", async () => {
  await seedAdmin();
  await seedUser("teacher-a", "teacher");
  await seedUser("teacher-b", "teacher");
  await seedUser("teacher-c", "teacher");

  const adminDb = testEnv.authenticatedContext("admin").firestore();
  const firstPage = await assertSucceeds(getDocs(query(
    collection(adminDb, "users"),
    where("role", "==", "teacher"),
    orderBy(documentId()),
    limit(2)
  )));
  assert.equal(firstPage.size, 2);

  const secondPage = await assertSucceeds(getDocs(query(
    collection(adminDb, "users"),
    where("role", "==", "teacher"),
    orderBy(documentId()),
    startAfter(firstPage.docs[firstPage.docs.length - 1]),
    limit(2)
  )));
  assert.equal(secondPage.size, 1);
  assert.notEqual(firstPage.docs[0].id, secondPage.docs[0].id);
  assert.notEqual(firstPage.docs[1].id, secondPage.docs[0].id);
});


test("admin student registry pagination includes legacy records without createdAt", async () => {
  await seedAdmin();
  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    const legacy = validStudentPayload({
      fullName: "Legacy Student",
      rollNumber: "000"
    });
    delete legacy.createdAt;
    await setDoc(doc(db, "students/student-1"), legacy);
    await setDoc(doc(db, "students/student-2"), validStudentPayload({
      fullName: "Student 2", rollNumber: "002"
    }));
    await setDoc(doc(db, "students/student-3"), validStudentPayload({
      fullName: "Student 3", rollNumber: "003"
    }));
  });

  const adminDb = testEnv.authenticatedContext("admin", {
    email: "admin@example.com"
  }).firestore();
  const baseQuery = query(
    collection(adminDb, "students"),
    orderBy(documentId())
  );
  const firstPage = await assertSucceeds(getDocs(query(baseQuery, limit(2))));
  expect(firstPage.docs.map(snapshot => snapshot.id)).toEqual([
    "student-1", "student-2"
  ]);
  expect(firstPage.docs[0].data()).not.toHaveProperty("createdAt");

  const secondPage = await assertSucceeds(getDocs(query(
    baseQuery,
    startAfter(firstPage.docs[firstPage.docs.length - 1]),
    limit(2)
  )));
  expect(secondPage.docs.map(snapshot => snapshot.id)).toEqual(["student-3"]);
  expect(firstPage.docs.map(snapshot => snapshot.id)
    .some(id => secondPage.docs.some(snapshot => snapshot.id === id))).toBe(false);
});

test("admin enrollment student picker reads bounded class-scoped pages", async () => {
  await seedAdmin();
  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db, "students", "grade1-a"), validStudentPayload({ fullName: "A Student", rollNumber: "001", section: "A" }));
    await setDoc(doc(db, "students", "grade1-b"), validStudentPayload({ fullName: "B Student", rollNumber: "002", section: "B" }));
    await setDoc(doc(db, "students", "grade1-c"), validStudentPayload({ fullName: "C Student", rollNumber: "003", section: "A" }));
    await setDoc(doc(db, "students", "grade2-a"), validStudentPayload({ fullName: "Other Grade", rollNumber: "004", class: "Grade 2", section: "A" }));
  });

  const adminDb = testEnv.authenticatedContext("admin", { email: "admin@example.com" }).firestore();
  const base = query(
    collection(adminDb, "students"),
    where("class", "==", "Grade 1"),
    orderBy(documentId())
  );
  const firstPage = await assertSucceeds(getDocs(query(base, limit(2))));
  expect(firstPage.docs.map((snapshot) => snapshot.id)).toEqual(["grade1-a", "grade1-b"]);
  const secondPage = await assertSucceeds(getDocs(query(base, startAfter(firstPage.docs[1]), limit(2))));
  expect(secondPage.docs.map((snapshot) => snapshot.id)).toEqual(["grade1-c"]);
  expect([...firstPage.docs, ...secondPage.docs].every((snapshot) => snapshot.data().class === "Grade 1")).toBe(true);
});


test("students can read marks through their admin-managed school student link only", async () => {
  await seedUser("auth-student", "student");
  await seedUser("other-student", "student");
  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db, "student_auth_links/auth-student"), {
      studentId: "school-student-42", linkedAt: new Date(), linkedBy: "admin"
    });
    await setDoc(doc(db, "marks_records/school-student-42_math_exam-1"), {
      studentId: "school-student-42", courseId: "math", class: "Grade 5", section: "A",
      assessmentId: "exam-1", assessmentTitle: "Midterm", assessmentType: "exam",
      teacherId: "teacher-1", score: 42, maxScore: 50, date: new Date(),
      createdAt: new Date(), updatedAt: new Date()
    });
    await setDoc(doc(db, "marks_records/other-school-student_math_exam-1"), {
      studentId: "other-school-student", courseId: "math", class: "Grade 5", section: "A",
      assessmentId: "exam-1", assessmentTitle: "Midterm", assessmentType: "exam",
      teacherId: "teacher-1", score: 40, maxScore: 50, date: new Date(),
      createdAt: new Date(), updatedAt: new Date()
    });
  });
  const linkedDb = testEnv.authenticatedContext("auth-student").firestore();
  const unlinkedDb = testEnv.authenticatedContext("other-student").firestore();
  await assertSucceeds(getDoc(doc(linkedDb, "marks_records/school-student-42_math_exam-1")));
  await assertFails(getDoc(doc(linkedDb, "marks_records/other-school-student_math_exam-1")));
  await assertFails(getDoc(doc(unlinkedDb, "marks_records/school-student-42_math_exam-1")));
  await assertFails(getDoc(doc(unlinkedDb, "marks_records/other-school-student_math_exam-1")));
});


test("currently assigned teacher can correct marks originally entered by a reassigned teacher", async () => {
  await seedUser("formerTeacher", "teacher");
  await seedUser("currentTeacher", "teacher");
  const createdAt = new Date("2026-10-01T08:00:00.000Z");
  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db, "course_assignments/c1_Grade 5_A"), {
      teacherId: "currentTeacher", courseId: "c1", class: "Grade 5",
      section: "A", active: true, createdAt
    });
    await setDoc(doc(db, "enrollments/student1_c1"), {
      studentId: "student1", courseId: "c1", class: "Grade 5",
      section: "A", active: true, createdAt,
      studentName: "Student One", rollNumber: "001"
    });
    await setDoc(doc(db, "marks_records/student1_c1_exam-reassigned"), {
      studentId: "student1", courseId: "c1", class: "Grade 5",
      section: "A", assessmentId: "exam-reassigned",
      assessmentTitle: "Midterm", assessmentType: "exam",
      teacherId: "formerTeacher", score: 35, maxScore: 50,
      date: createdAt, createdAt, updatedAt: createdAt
    });
  });

  const currentDb = testEnv.authenticatedContext("currentTeacher", {
    email: "currentTeacher@example.com"
  }).firestore();
  const formerDb = testEnv.authenticatedContext("formerTeacher", {
    email: "formerTeacher@example.com"
  }).firestore();
  const markPath = "marks_records/student1_c1_exam-reassigned";

  await assertSucceeds(updateDoc(doc(currentDb, markPath), {
    score: 42, updatedAt: new Date("2026-10-02T08:00:00.000Z")
  }));
  await assertFails(updateDoc(doc(formerDb, markPath), {
    score: 44, updatedAt: new Date("2026-10-02T09:00:00.000Z")
  }));

  const saved = await getDoc(doc(currentDb, markPath));
  expect(saved.data().teacherId).toBe("formerTeacher");
  expect(saved.data().score).toBe(42);
});


test("teacher-published marks are readable by the linked student and isolated from other students", async () => {
  await seedUser("assignedTeacher", "teacher");
  await seedUser("auth-student-42", "student");
  await seedUser("auth-student-99", "student");
  const createdAt = new Date("2026-12-01T08:00:00.000Z");

  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db, "student_auth_links/auth-student-42"), {
      studentId: "school-student-42", linkedAt: createdAt, linkedBy: "admin"
    });
    await setDoc(doc(db, "course_assignments/math_Grade 5_A"), {
      teacherId: "assignedTeacher", courseId: "math", class: "Grade 5",
      section: "A", active: true, createdAt
    });
    await setDoc(doc(db, "enrollments/school-student-42_math"), {
      studentId: "school-student-42", courseId: "math", class: "Grade 5",
      section: "A", active: true, createdAt,
      studentName: "Student Forty Two", rollNumber: "042"
    });
  });

  const teacherDb = testEnv.authenticatedContext("assignedTeacher", {
    email: "assignedTeacher@example.com"
  }).firestore();
  const studentDb = testEnv.authenticatedContext("auth-student-42", {
    email: "auth-student-42@example.com"
  }).firestore();
  const otherStudentDb = testEnv.authenticatedContext("auth-student-99", {
    email: "auth-student-99@example.com"
  }).firestore();

  const publishedMark = {
    studentId: "school-student-42", courseId: "math", class: "Grade 5",
    section: "A", assessmentId: "midterm-2026", assessmentTitle: "Midterm",
    assessmentType: "exam", teacherId: "assignedTeacher", score: 42,
    maxScore: 50, date: createdAt, createdAt, updatedAt: createdAt
  };

  // This is the same canonical document shape used by MarksRepository.
  await assertSucceeds(setDoc(
    doc(teacherDb, "marks_records/school-student-42_math_midterm-2026"),
    publishedMark
  ));

  // The linked account can query and read its school-student records.
  const ownMarks = await assertSucceeds(getDocs(query(
    collection(studentDb, "marks_records"),
    where("studentId", "==", "school-student-42")
  )));
  expect(ownMarks.docs.map(snapshot => snapshot.id)).toEqual([
    "school-student-42_math_midterm-2026"
  ]);
  expect(ownMarks.docs[0].data().score).toBe(42);

  // A score correction by the assigned teacher is visible to the linked student.
  const correctedAt = new Date("2026-12-02T08:00:00.000Z");
  await assertSucceeds(updateDoc(
    doc(teacherDb, "marks_records/school-student-42_math_midterm-2026"),
    { score: 47, updatedAt: correctedAt }
  ));
  const correctedMarks = await assertSucceeds(getDocs(query(
    collection(studentDb, "marks_records"),
    where("studentId", "==", "school-student-42")
  )));
  expect(correctedMarks.docs).toHaveLength(1);
  expect(correctedMarks.docs[0].data().score).toBe(47);
  expect(correctedMarks.docs[0].data().maxScore).toBe(50);
  expect(correctedMarks.docs[0].data().createdAt.toDate().toISOString()).toBe(createdAt.toISOString());
  expect(correctedMarks.docs[0].data().teacherId).toBe("assignedTeacher");
  expect(correctedMarks.docs[0].data().updatedAt.toDate().toISOString()).toBe(correctedAt.toISOString());

  // A different student cannot read this record, even when querying the collection.
  await assertFails(getDocs(query(
    collection(otherStudentDb, "marks_records"),
    where("studentId", "==", "school-student-42")
  )));
});


test("students can submit and edit only their own published homework response", async () => {
  await seedUser("student1", "student");
  await seedUser("student2", "student");
  await seedUser("teacher1", "teacher");
  await seedUser("teacher2", "teacher");
  const now = new Date("2026-12-12T08:00:00.000Z");

  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db, "student_auth_links/student1"), {
      studentId: "school-student-1", linkedAt: now, linkedBy: "admin"
    });
    await setDoc(doc(db, "student_auth_links/student2"), {
      studentId: "school-student-2", linkedAt: now, linkedBy: "admin"
    });
    await setDoc(doc(db, "students/school-student-1"), validStudentPayload({
      class: "Grade 7", section: "A"
    }));
    await setDoc(doc(db, "students/school-student-2"), validStudentPayload({
      class: "Grade 8", section: "B"
    }));
    await setDoc(doc(db, "course_assignments/math_Grade 7_A"), {
      teacherId: "teacher1", courseId: "math", class: "Grade 7",
      section: "A", active: true, createdAt: now
    });
    await setDoc(doc(db, "homework_assignments/homework-1"), {
      teacherId: "teacher1", courseId: "math", class: "Grade 7",
      section: "A", title: "Fractions", instructions: "Show your work.",
      dueAt: null, isPublished: true, createdAt: now, updatedAt: now
    });
    await setDoc(doc(db, "homework_assignments/draft-1"), {
      teacherId: "teacher1", courseId: "math", class: "Grade 7",
      section: "A", title: "Draft", instructions: "Not published.",
      dueAt: null, isPublished: false, createdAt: now, updatedAt: now
    });
  });

  const studentDb = testEnv.authenticatedContext("student1", {
    email: "student1@example.com"
  }).firestore();
  const otherStudentDb = testEnv.authenticatedContext("student2", {
    email: "student2@example.com"
  }).firestore();
  const teacherDb = testEnv.authenticatedContext("teacher1", {
    email: "teacher1@example.com"
  }).firestore();
  const otherTeacherDb = testEnv.authenticatedContext("teacher2", {
    email: "teacher2@example.com"
  }).firestore();
  const submissionRef = doc(studentDb, "homework_submissions/homework-1_school-student-1");
  const payload = {
    homeworkId: "homework-1",
    studentId: "school-student-1",
    authUid: "student1",
    class: "Grade 7",
    section: "A",
    courseId: "math",
    response: "The answer is 3/4.",
    submittedAt: now,
    updatedAt: now
  };

  await assertSucceeds(setDoc(submissionRef, payload));
  await assertSucceeds(getDoc(submissionRef));
  await assertSucceeds(getDocs(query(
    collection(studentDb, "homework_submissions"),
    where("studentId", "==", "school-student-1"),
    where("authUid", "==", "student1"),
    where("homeworkId", "==", "homework-1"),
    where("class", "==", "Grade 7"),
    where("section", "==", "A")
  )));
  // The student status listener intentionally queries all of this student's
  // submissions without one homeworkId filter; ownership remains provable
  // from the student, Auth UID, class and section equality constraints.
  const ownSubmissionStatuses = await assertSucceeds(getDocs(query(
    collection(studentDb, "homework_submissions"),
    where("studentId", "==", "school-student-1"),
    where("authUid", "==", "student1"),
    where("class", "==", "Grade 7"),
    where("section", "==", "A")
  )));
  expect(ownSubmissionStatuses.docs.map(snapshot => snapshot.id)).toEqual([
    "homework-1_school-student-1"
  ]);
  await assertSucceeds(updateDoc(submissionRef, {
    response: "The corrected answer is 3/4.",
    updatedAt: new Date("2026-12-12T09:00:00.000Z")
  }));
  await assertFails(getDoc(doc(otherStudentDb,
    "homework_submissions/homework-1_school-student-1")));
  await assertSucceeds(getDoc(doc(teacherDb,
    "homework_submissions/homework-1_school-student-1")));
  const teacherSubmissions = await assertSucceeds(getDocs(query(
    collection(teacherDb, "homework_submissions"),
    where("homeworkId", "==", "homework-1")
  )));
  expect(teacherSubmissions.docs.map(snapshot => snapshot.id)).toEqual([
    "homework-1_school-student-1"
  ]);
  await assertFails(getDocs(query(
    collection(otherTeacherDb, "homework_submissions"),
    where("homeworkId", "==", "homework-1")
  )));
  await assertFails(setDoc(doc(studentDb,
    "homework_submissions/draft-1_school-student-1"), {
      ...payload, homeworkId: "draft-1"
    }));
  await assertFails(setDoc(doc(otherStudentDb,
    "homework_submissions/homework-1_school-student-2"), {
      ...payload,
      studentId: "school-student-2",
      authUid: "student1",
      class: "Grade 8",
      section: "B"
    }));
  await assertFails(updateDoc(submissionRef, {
    studentId: "school-student-2",
    updatedAt: new Date("2026-12-12T10:00:00.000Z")
  }));
  await assertFails(setDoc(doc(studentDb,
    "homework_submissions/homework-1_school-student-1-too-long"), {
      ...payload, response: "x".repeat(5001)
    }));
});


test("teacher attendance is restricted to the assigned active teacher and active enrollment", async () => {
  const createdAt = new Date("2026-12-17T08:00:00.000Z");
  await seedUser("attendanceTeacher", "teacher");
  await seedUser("otherAttendanceTeacher", "teacher");
  await seedUser("disabledAttendanceTeacher", "teacher");
  await seedUser("attendanceStudent", "student");

  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await updateDoc(doc(db, "users/disabledAttendanceTeacher"), {
      accountDisabled: true
    });

    await setDoc(doc(db, "course_assignments/math_Grade 7_A"), {
      teacherId: "attendanceTeacher", courseId: "math", class: "Grade 7",
      section: "A", active: true, createdAt
    });
    await setDoc(doc(db, "course_assignments/science_Grade 7_A"), {
      teacherId: "disabledAttendanceTeacher", courseId: "science", class: "Grade 7",
      section: "A", active: true, createdAt
    });
    await setDoc(doc(db, "enrollments/school-student-1_math"), {
      studentId: "school-student-1", courseId: "math", class: "Grade 7",
      section: "A", active: true, createdAt,
      studentName: "Student One", rollNumber: "001"
    });
    await setDoc(doc(db, "enrollments/school-student-1_science"), {
      studentId: "school-student-1", courseId: "science", class: "Grade 7",
      section: "A", active: true, createdAt,
      studentName: "Student One", rollNumber: "001"
    });
  });

  const assignedTeacherDb = testEnv.authenticatedContext("attendanceTeacher", {
    email: "attendanceTeacher@example.com"
  }).firestore();
  const otherTeacherDb = testEnv.authenticatedContext("otherAttendanceTeacher", {
    email: "otherAttendanceTeacher@example.com"
  }).firestore();
  const disabledTeacherDb = testEnv.authenticatedContext("disabledAttendanceTeacher", {
    email: "disabledAttendanceTeacher@example.com"
  }).firestore();

  const attendanceRef = doc(
    assignedTeacherDb,
    "attendance_records/school-student-1_math_2026-12-17"
  );
  const attendance = {
    studentId: "school-student-1",
    courseId: "math",
    class: "Grade 7",
    section: "A",
    dateKey: "2026-12-17",
    status: "present",
    markedBy: "attendanceTeacher",
    createdAt,
    updatedAt: createdAt,
    note: "On time"
  };

  // The assigned active teacher can create, read and correct attendance.
  await assertSucceeds(setDoc(attendanceRef, attendance));
  await assertSucceeds(getDoc(attendanceRef));
  const correctedAt = new Date("2026-12-17T09:00:00.000Z");
  await assertSucceeds(updateDoc(attendanceRef, {
    status: "late",
    updatedAt: correctedAt
  }));

  // A different teacher cannot read or change another teacher's attendance.
  await assertFails(getDoc(doc(
    otherTeacherDb,
    "attendance_records/school-student-1_math_2026-12-17"
  )));
  await assertFails(updateDoc(doc(
    otherTeacherDb,
    "attendance_records/school-student-1_math_2026-12-17"
  ), {
    status: "absent",
    markedBy: "otherAttendanceTeacher",
    updatedAt: new Date("2026-12-17T10:00:00.000Z")
  }));

  // Even an assignment does not authorize a teacher whose account is disabled.
  await assertFails(setDoc(doc(
    disabledTeacherDb,
    "attendance_records/school-student-1_science_2026-12-17"
  ), {
    ...attendance,
    courseId: "science",
    markedBy: "disabledAttendanceTeacher"
  }));

  // An assigned teacher cannot mark a student who is not actively enrolled
  // in the matching course, class and section.
  await assertFails(setDoc(doc(
    assignedTeacherDb,
    "attendance_records/school-student-2_math_2026-12-17"
  ), {
    ...attendance,
    studentId: "school-student-2"
  }));

  // Record identity and authenticated marker identity are immutable/verified.
  await assertFails(setDoc(doc(
    assignedTeacherDb,
    "attendance_records/forged-id"
  ), attendance));
  await assertFails(setDoc(doc(
    assignedTeacherDb,
    "attendance_records/school-student-1_math_2026-12-18"
  ), {
    ...attendance,
    dateKey: "2026-12-18",
    markedBy: "otherAttendanceTeacher"
  }));
});


test("student auth UID links are admin-managed and readable only by the linked account", async () => {
  await seedAdmin();
  await seedUser("linked-student", "student");
  await seedUser("other-student", "student");
  await seedUser("teacher-account", "teacher");

  await testEnv.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "students/school-record-1"),
      validStudentPayload());
  });

  const adminDb = testEnv.authenticatedContext("admin").firestore();
  const linkedDb = testEnv.authenticatedContext("linked-student").firestore();
  const otherStudentDb = testEnv.authenticatedContext("other-student").firestore();
  const teacherDb = testEnv.authenticatedContext("teacher-account").firestore();
  const link = {
    studentId: "school-record-1",
    linkedAt: new Date(),
    linkedBy: "admin"
  };

  // Only an administrator can create the UID -> school-record mapping.
  await assertSucceeds(setDoc(
    doc(adminDb, "student_auth_links/linked-student"), link
  ));
  await assertFails(setDoc(
    doc(linkedDb, "student_auth_links/other-student"), {
      ...link, linkedBy: "linked-student"
    }
  ));
  await assertFails(setDoc(
    doc(teacherDb, "student_auth_links/teacher-account"), {
      ...link, linkedBy: "teacher-account"
    }
  ));

  // A student can resolve only the link document addressed by their own Auth UID.
  const ownLink = await assertSucceeds(getDoc(
    doc(linkedDb, "student_auth_links/linked-student")
  ));
  assert.equal(ownLink.data().studentId, "school-record-1");
  await assertFails(getDoc(
    doc(otherStudentDb, "student_auth_links/linked-student")
  ));
  await assertFails(getDocs(collection(linkedDb, "student_auth_links")));

  // The administrator can maintain and remove the mapping.
  await assertSucceeds(updateDoc(
    doc(adminDb, "student_auth_links/linked-student"), {
      linkedAt: new Date(), linkedBy: "admin"
    }
  ));
  await assertSucceeds(deleteDoc(
    doc(adminDb, "student_auth_links/linked-student")
  ));
});

test("student auth UID links reject missing school records and non-student accounts", async () => {
  await seedAdmin();
  await seedUser("student-account", "student");
  await seedUser("teacher-account", "teacher");

  await testEnv.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "students/valid-school-record"),
      validStudentPayload());
  });

  const adminDb = testEnv.authenticatedContext("admin").firestore();
  const validLink = {
    studentId: "valid-school-record",
    linkedAt: new Date(),
    linkedBy: "admin"
  };

  await assertFails(setDoc(
    doc(adminDb, "student_auth_links/student-account"), {
      ...validLink,
      studentId: "missing-school-record"
    }
  ));
  await assertFails(setDoc(
    doc(adminDb, "student_auth_links/teacher-account"), validLink
  ));
  await assertSucceeds(setDoc(
    doc(adminDb, "student_auth_links/student-account"), validLink
  ));
});


test("inactive courses reject direct assignment and enrollment creation or reactivation", async () => {
  await seedAdmin();
  await seedUser("courseTeacher", "teacher");
  await testEnv.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await setDoc(doc(db, "students/course-student-1"), validStudentPayload({
      class: "Grade 5", section: "A"
    }));
    await setDoc(doc(db, "students/course-student-2"), validStudentPayload({
      class: "Grade 5", section: "B"
    }));
  });

  const adminDb = testEnv.authenticatedContext("admin", {
    email: "admin@example.com"
  }).firestore();
  const now = new Date("2026-12-22T08:00:00.000Z");

  await assertSucceeds(setDoc(doc(adminDb, "courses/course-inactive-guard"), {
    name: "Science", code: "SCI5", description: "", gradeLevel: "Grade 5",
    active: true, createdAt: now, updatedAt: now
  }));
  await assertSucceeds(setDoc(doc(adminDb, "school_classes/Grade 5"), {
    className: "Grade 5", sections: ["A", "B"], active: true,
    createdAt: now, updatedAt: now
  }));

  const assignmentA = doc(adminDb,
    "course_assignments/course-inactive-guard_Grade 5_A");
  await assertSucceeds(setDoc(assignmentA, {
    teacherId: "courseTeacher", courseId: "course-inactive-guard",
    class: "Grade 5", section: "A", active: true, createdAt: now
  }));

  const enrollmentA = doc(adminDb,
    "enrollments/course-student-1_course-inactive-guard");
  await assertSucceeds(setDoc(enrollmentA, {
    studentId: "course-student-1", courseId: "course-inactive-guard",
    class: "Grade 5", section: "A", active: true, createdAt: now,
    studentName: "Student One", rollNumber: "001"
  }));

  // Simulate an administrator deactivating a course while clients may still
  // attempt direct Firestore writes. The security rules, not just the UI,
  // must reject new active records and reactivation.
  const lockRef = doc(adminDb, "course_deactivation_locks/course-inactive-guard");
  await assertFails(updateDoc(doc(adminDb, "courses/course-inactive-guard"), {
    active: false, updatedAt: new Date("2026-12-22T08:05:00.000Z")
  }));
  await assertSucceeds(setDoc(lockRef, {
    courseId: "course-inactive-guard",
    createdAt: now,
    expiresAt: new Date(Date.now() + 5 * 60 * 1000)
  }));
  await assertSucceeds(updateDoc(doc(adminDb, "courses/course-inactive-guard"), {
    active: false, updatedAt: new Date("2026-12-22T08:05:00.000Z")
  }));
  await assertSucceeds(deleteDoc(lockRef));

  await assertFails(setDoc(doc(adminDb,
    "course_assignments/course-inactive-guard_Grade 5_B"), {
      teacherId: "courseTeacher", courseId: "course-inactive-guard",
      class: "Grade 5", section: "B", active: true, createdAt: now
    }));
  await assertFails(updateDoc(assignmentA, { active: true }));

  await assertFails(setDoc(doc(adminDb,
    "enrollments/course-student-2_course-inactive-guard"), {
      studentId: "course-student-2", courseId: "course-inactive-guard",
      class: "Grade 5", section: "B", active: true, createdAt: now,
      studentName: "Student Two", rollNumber: "002"
    }));
  await assertFails(updateDoc(enrollmentA, { active: true }));

  // Closing existing records remains possible while the course is inactive.
  await assertSucceeds(updateDoc(assignmentA, { active: false }));
  await assertSucceeds(updateDoc(enrollmentA, { active: false }));
});


test("course deactivation lock blocks concurrent active assignment and enrollment writes", async () => {
  await seedAdmin();
  await seedUser("courseRaceTeacher", "teacher");
  await testEnv.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "students/course-race-student"),
      validStudentPayload({ class: "Grade 6", section: "A" }));
  });
  const adminDb = testEnv.authenticatedContext("admin", {
    email: "admin@example.com"
  }).firestore();
  const now = new Date("2026-12-22T09:00:00.000Z");
  await assertSucceeds(setDoc(doc(adminDb, "courses/course-race"), {
    name: "English", code: "ENG6", description: "", gradeLevel: "Grade 6",
    active: true, createdAt: now, updatedAt: now
  }));
  await assertSucceeds(setDoc(doc(adminDb, "school_classes/Grade 6"), {
    className: "Grade 6", sections: ["A"], active: true,
    createdAt: now, updatedAt: now
  }));
  await assertSucceeds(setDoc(doc(adminDb, "course_assignments/course-race_Grade 6_A"), {
    teacherId: "courseRaceTeacher", courseId: "course-race",
    class: "Grade 6", section: "A", active: true, createdAt: now
  }));

  const lockRef = doc(adminDb, "course_deactivation_locks/course-race");
  await assertSucceeds(setDoc(lockRef, {
    courseId: "course-race",
    createdAt: now,
    expiresAt: new Date(Date.now() + 5 * 60 * 1000)
  }));

  // Existing assignment is not reactivated and a new enrollment cannot be
  // created while deactivation is checking dependencies.
  await assertFails(setDoc(doc(adminDb, "enrollments/course-race-student_course-race"), {
    studentId: "course-race-student", courseId: "course-race",
    class: "Grade 6", section: "A", active: true, createdAt: now,
    studentName: "Course Race Student", rollNumber: "006"
  }));
  await assertFails(updateDoc(doc(adminDb, "course_assignments/course-race_Grade 6_A"), {
    active: true
  }));

  // Once the lock is released, normal enrollment creation is available again.
  await assertSucceeds(deleteDoc(lockRef));
  await assertSucceeds(setDoc(doc(adminDb, "enrollments/course-race-student_course-race"), {
    studentId: "course-race-student", courseId: "course-race",
    class: "Grade 6", section: "A", active: true, createdAt: now,
    studentName: "Course Race Student", rollNumber: "006"
  }));
});
