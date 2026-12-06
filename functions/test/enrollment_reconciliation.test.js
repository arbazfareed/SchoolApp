const test = require("node:test");
const assert = require("node:assert/strict");
const {
  reconcileInvalidAssignments,
  shouldReconcileCourse,
  shouldReconcileClass,
  shouldReconcileTeacher,
} = require("../src/enrollment_reconciliation");

function harness(seed) {
  const records = new Map(Object.entries(seed));
  const commits = [];
  const ref = (path) => ({
    path,
    async get() {
      const value = records.get(path);
      return { exists: value !== undefined, data: () => value };
    },
  });
  const firestore = {
    doc: ref,
    collection(name) {
      const filters = [];
      const query = {
        where(field, _operator, value) { filters.push([field, value]); return query; },
        async get() {
          const prefix = name + "/";
          const docs = [];
          for (const [path, data] of records.entries()) {
            if (!path.startsWith(prefix)) continue;
            if (filters.every(([field, value]) => data[field] === value)) {
              docs.push({
                id: path.slice(prefix.length),
                ref: { path },
                data: () => data,
              });
            }
          }
          return { docs };
        },
      };
      return query;
    },
    batch() {
      const writes = [];
      return {
        update(documentRef, data) { writes.push([documentRef.path, data]); },
        async commit() {
          commits.push(writes.length);
          for (const [path, data] of writes) {
            records.set(path, { ...records.get(path), ...data });
          }
        },
      };
    },
  };
  return { firestore, records, commits };
}

function baseSeed() {
  return {
    "courses/science": { active: true, gradeLevel: "Grade 9" },
    "school_classes/Grade 9": { active: true, sections: ["A", "B"] },
    "users/teacher1": { role: "teacher", accountDisabled: false },
    "users/teacher2": { role: "teacher", accountDisabled: true },
    "course_assignments/science_Grade 9_A": {
      courseId: "science", class: "Grade 9", section: "A", teacherId: "teacher1", active: true,
    },
    "course_assignments/science_Grade 9_B": {
      courseId: "science", class: "Grade 9", section: "B", teacherId: "teacher2", active: true,
    },
    "enrollments/student1_science": {
      courseId: "science", class: "Grade 9", section: "B", active: true,
    },
    "enrollments/student2_science": {
      courseId: "science", class: "Grade 9", section: "A", active: true,
    },
    "enrollments/old_history": {
      courseId: "science", class: "Grade 9", section: "B", active: false,
    },
  };
}

test("deactivates invalid teacher assignments and their active enrollments only", async () => {
  const { firestore, records } = harness(baseSeed());
  const result = await reconcileInvalidAssignments({
    firestore, kind: "teacher", documentId: "teacher2",
  });
  assert.deepEqual(result, { assignmentsDeactivated: 1, enrollmentsDeactivated: 1 });
  assert.equal(records.get("course_assignments/science_Grade 9_B").active, false);
  assert.equal(records.get("enrollments/student1_science").active, false);
  assert.equal(records.get("enrollments/student2_science").active, true);
  assert.equal(records.get("enrollments/old_history").active, false);
});

test("deactivates enrollments when a course becomes inactive", async () => {
  const seed = baseSeed();
  seed["courses/science"].active = false;
  const { firestore, records } = harness(seed);
  const result = await reconcileInvalidAssignments({
    firestore, kind: "course", documentId: "science",
  });
  assert.deepEqual(result, { assignmentsDeactivated: 2, enrollmentsDeactivated: 2 });
  assert.equal(records.get("course_assignments/science_Grade 9_A").active, false);
  assert.equal(records.get("course_assignments/science_Grade 9_B").active, false);
  assert.equal(records.get("enrollments/old_history").active, false);
});

test("deactivates assignments and enrollments when a section is removed", async () => {
  const seed = baseSeed();
  // Keep the other assignment valid so this test isolates section removal.
  seed["users/teacher2"].accountDisabled = false;
  seed["school_classes/Grade 9"].sections = ["B"];
  const { firestore, records } = harness(seed);
  const result = await reconcileInvalidAssignments({
    firestore, kind: "class", documentId: "Grade 9",
  });
  assert.deepEqual(result, { assignmentsDeactivated: 1, enrollmentsDeactivated: 1 });
  assert.equal(records.get("course_assignments/science_Grade 9_A").active, false);
  assert.equal(records.get("course_assignments/science_Grade 9_B").active, true);
});

test("retries are idempotent and leave valid assignments untouched", async () => {
  const { firestore, records, commits } = harness(baseSeed());
  await reconcileInvalidAssignments({ firestore, kind: "teacher", documentId: "teacher2" });
  const again = await reconcileInvalidAssignments({
    firestore, kind: "teacher", documentId: "teacher2",
  });
  assert.deepEqual(again, { assignmentsDeactivated: 0, enrollmentsDeactivated: 0 });
  assert.equal(records.get("course_assignments/science_Grade 9_A").active, true);
  assert.equal(commits.length, 1);
});

test("reconciliation triggers only on changes that can invalidate placements", () => {
  assert.equal(shouldReconcileCourse({ active: true, gradeLevel: "9" }, { active: false, gradeLevel: "9" }), true);
  assert.equal(shouldReconcileCourse({ active: true, gradeLevel: "9" }, { active: true, gradeLevel: "10" }), true);
  assert.equal(shouldReconcileClass({ active: true, sections: ["A", "B"] }, { active: true, sections: ["A"] }), true);
  assert.equal(shouldReconcileClass({ active: true, sections: ["A"] }, { active: true, sections: ["A"] }), false);
  assert.equal(shouldReconcileTeacher({ accountDisabled: false }, { accountDisabled: true }), true);
  assert.equal(shouldReconcileTeacher({ accountDisabled: true }, { accountDisabled: false }), false);
});
