const { initializeTestEnvironment, assertSucceeds, assertFails } = require("@firebase/rules-unit-testing");
const { doc, getDoc, setDoc, updateDoc, deleteDoc, collection, getDocs } = require("firebase/firestore");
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

test("unauthenticated users cannot read profiles or student records", async () => {
  await seedUser("student1");
  await testEnv.withSecurityRulesDisabled(async context => {
    await setDoc(doc(context.firestore(), "students/student1"), { name: "Student" });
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

test("self-registration allows only student or teacher with matching email and UID", async () => {
  const db = testEnv.authenticatedContext("newstudent", { email: "newstudent@example.com" }).firestore();
  const profile = { fullName: "New Student", email: "newstudent@example.com", role: "student", createdAt: new Date() };
  await assertSucceeds(setDoc(doc(db, "users/newstudent"), profile));
  const badRoleDb = testEnv.authenticatedContext("badrole", { email: "badrole@example.com" }).firestore();
  await assertFails(setDoc(doc(badRoleDb, "users/badrole"), { ...profile, email: "badrole@example.com", role: "admin" }));
});

test("student records are admin-only", async () => {
  await seedAdmin(); await seedUser("teacher1", "teacher");
  const adminDb = testEnv.authenticatedContext("admin").firestore();
  const teacherDb = testEnv.authenticatedContext("teacher1", { email: "teacher1@example.com" }).firestore();
  await assertSucceeds(setDoc(doc(adminDb, "students/s1"), { name: "S1" }));
  await assertFails(getDoc(doc(teacherDb, "students/s1")));
  await assertFails(setDoc(doc(teacherDb, "students/s2"), { name: "S2" }));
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
  await assertSucceeds(setDoc(doc(adminDb, "announcements/new"), { title: "New", message: "M", audience: "all", authorId: "admin", isActive: true }));
  await assertSucceeds(getDoc(doc(studentDb, "announcements/a1")));
  await assertFails(getDoc(doc(studentDb, "announcements/t1")));
  await assertFails(getDoc(doc(studentDb, "announcements/off")));
  await assertSucceeds(getDoc(doc(teacherDb, "announcements/t1")));
  await assertFails(setDoc(doc(studentDb, "announcements/unauthorized"), { title: "X", message: "Y", audience: "all", isActive: true }));
});

test("unknown collection access is denied", async () => {
  const db = testEnv.authenticatedContext("anyuser").firestore();
  await assertFails(getDoc(doc(db, "unlisted/x")));
});
