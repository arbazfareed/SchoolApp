const { initializeTestEnvironment, assertSucceeds, assertFails } = require("@firebase/rules-unit-testing");
const { doc, setDoc, updateDoc, getDoc, getDocs, collection, query, where } = require("firebase/firestore");
const fs = require("fs");
const path = require("path");

let env;
beforeAll(async () => {
  env = await initializeTestEnvironment({
    projectId: "schoolapp-42aa5-security-audit",
    firestore: { rules: fs.readFileSync(path.resolve(__dirname, "../../firestore.rules"), "utf8") },
  });
});
afterAll(async () => { if (env) await env.cleanup(); });
beforeEach(async () => { await env.clearFirestore(); });

async function seed() {
  await env.withSecurityRulesDisabled(async ctx => {
    const db = ctx.firestore();
    await setDoc(doc(db, "users/admin"), { role: "admin" });
    await setDoc(doc(db, "users/teacher1"), { role: "teacher" });
    await setDoc(doc(db, "users/teacher2"), { role: "teacher" });
    await setDoc(doc(db, "users/student1"), { role: "student" });
    await setDoc(doc(db, "users/student2"), { role: "student" });
    await setDoc(doc(db, "course_assignments/course1_Grade8_A"), {
      teacherId: "teacher1", courseId: "course1", class: "Grade8", section: "A",
      active: true, createdAt: new Date(),
    });
    await setDoc(doc(db, "enrollments/student1_course1"), {
      studentId: "student1", courseId: "course1", class: "Grade8", section: "A",
      active: true, createdAt: new Date(), studentName: "Student One", rollNumber: "1",
    });
  });
}

test("teacher cannot read roster data when the matching assignment is inactive", async () => {
  await seed();
  await env.withSecurityRulesDisabled(async ctx => {
    await setDoc(doc(ctx.firestore(), "course_assignments/course1_Grade8_A"), {
      teacherId: "teacher1", courseId: "course1", class: "Grade8", section: "A",
      active: false, createdAt: new Date(),
    });
  });
  const db = env.authenticatedContext("teacher1").firestore();
  const roster = query(collection(db, "enrollments"),
    where("courseId", "==", "course1"), where("class", "==", "Grade8"),
    where("section", "==", "A"), where("active", "==", true));
  await assertFails(getDocs(roster));
});

test("teacher cannot read enrollment records for a different assignment", async () => {
  await seed();
  const db = env.authenticatedContext("teacher2").firestore();
  await assertFails(getDoc(doc(db, "enrollments/student1_course1")));
});

test("student cannot read enrollment documents, even their own", async () => {
  await seed();
  const db = env.authenticatedContext("student1").firestore();
  await assertFails(getDoc(doc(db, "enrollments/student1_course1")));
});

test("assignment document reads are limited to admin and its assigned teacher", async () => {
  await seed();
  const assigned = env.authenticatedContext("teacher1").firestore();
  const other = env.authenticatedContext("teacher2").firestore();
  const student = env.authenticatedContext("student1").firestore();
  const admin = env.authenticatedContext("admin").firestore();
  await assertSucceeds(getDoc(doc(assigned, "course_assignments/course1_Grade8_A")));
  await assertFails(getDoc(doc(other, "course_assignments/course1_Grade8_A")));
  await assertFails(getDoc(doc(student, "course_assignments/course1_Grade8_A")));
  await assertSucceeds(getDoc(doc(admin, "course_assignments/course1_Grade8_A")));
});

test("student role cannot read admin-managed class or course registry", async () => {
  await seed();
  await env.withSecurityRulesDisabled(async ctx => {
    const db = ctx.firestore();
    await setDoc(doc(db, "school_classes/Grade8"), {
      className: "Grade8", sections: ["A"], active: true, createdAt: new Date(), updatedAt: new Date(),
    });
    await setDoc(doc(db, "courses/course1"), {
      name: "Math", code: "M1", description: "", gradeLevel: "8",
      active: true, createdAt: new Date(), updatedAt: new Date(),
    });
  });
  const db = env.authenticatedContext("student1").firestore();
  await assertFails(getDoc(doc(db, "school_classes/Grade8")));
  await assertFails(getDoc(doc(db, "courses/course1")));
});


test("legacy parent profiles receive no access and parent announcement audiences are rejected", async () => {
  await seed();
  await env.withSecurityRulesDisabled(async ctx => {
    const db = ctx.firestore();
    await setDoc(doc(db, "users/legacy-parent"), {
      role: "parent", fullName: "Legacy Parent", email: "legacy-parent@example.com"
    });
    await setDoc(doc(db, "announcements/legacy-parent-notice"), {
      title: "Legacy notice", message: "Not supported", audience: "parents",
      isUrgent: false, authorId: "admin", authorName: "Admin",
      createdAt: new Date(), isActive: true
    });
  });

  const adminDb = env.authenticatedContext("admin").firestore();
  const legacyParentDb = env.authenticatedContext("legacy-parent").firestore();

  // A legacy profile cannot read parent-targeted announcements or school data.
  await assertFails(getDoc(doc(legacyParentDb, "announcements/legacy-parent-notice")));
  await assertFails(getDoc(doc(legacyParentDb, "students/student1")));
  await assertFails(getDoc(doc(legacyParentDb, "courses/course1")));

  // The supported role model does not allow administrators to create parent
  // audience announcements or promote a profile into a parent role.
  await assertFails(setDoc(doc(adminDb, "announcements/new-parent-notice"), {
    title: "Parent notice", message: "Unsupported audience", audience: "parents",
    isUrgent: false, authorId: "admin", authorName: "Admin",
    createdAt: new Date(), isActive: true
  }));
  await assertFails(updateDoc(doc(adminDb, "users/legacy-parent"), {
    role: "parent"
  }));
});
