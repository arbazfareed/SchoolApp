const test = require("node:test");
const assert = require("node:assert/strict");
const { getAssignedStudentContactPhoneHandler } = require("../src/teacher_student_contact");

function harness({
  teacher = { role: "teacher", accountDisabled: false },
  assignment = {
    teacherId: "teacher-1", courseId: "math", class: "Grade 8",
    section: "A", active: true,
  },
  enrolled = true,
  student = { additionalData: { phone: "+92 300 1234567" } },
} = {}) {
  const reads = [];
  const firestore = {
    doc(path) {
      reads.push(path);
      const values = {
        "users/teacher-1": teacher,
        "course_assignments/math_Grade 8_A": assignment,
        "students/student-1": student,
      };
      return {
        async get() {
          const value = values[path];
          return { exists: value != null, data: () => value };
        },
      };
    },
    collection(name) {
      assert.equal(name, "enrollments");
      const query = {
        where(field, operator, value) {
          assert.equal(operator, "==");
          return query;
        },
        limit(count) {
          assert.equal(count, 1);
          return query;
        },
        async get() {
          return { empty: !enrolled, docs: enrolled ? [{}] : [] };
        },
      };
      return query;
    },
  };
  return {
    reads,
    handler: getAssignedStudentContactPhoneHandler({ firestore }),
  };
}

const request = {
  auth: { uid: "teacher-1" },
  data: {
    studentId: "student-1",
    courseId: "math",
    className: "Grade 8",
    section: "A",
  },
};

test("returns only the saved contact phone for an actively assigned teacher and enrolled student", async () => {
  const { handler, reads } = harness();
  assert.deepEqual(await handler(request), { phone: "+92 300 1234567" });
  assert.deepEqual(reads, [
    "users/teacher-1",
    "course_assignments/math_Grade 8_A",
    "students/student-1",
  ]);
});

test("requires authentication and an active teacher profile", async () => {
  const { handler: unauthenticated } = harness();
  await assert.rejects(unauthenticated({ data: request.data }), { code: "unauthenticated" });

  const { handler: disabled } = harness({
    teacher: { role: "teacher", accountDisabled: true },
  });
  await assert.rejects(disabled(request), { code: "permission-denied" });
});

test("rejects a teacher who does not own the active class assignment", async () => {
  const { handler } = harness({
    assignment: { ...request.data, teacherId: "another-teacher", active: true },
  });
  await assert.rejects(handler(request), { code: "permission-denied" });
});

test("requires the student to be actively enrolled in the exact assigned class", async () => {
  const { handler, reads } = harness({ enrolled: false });
  await assert.rejects(handler(request), { code: "permission-denied" });
  assert.equal(reads.includes("students/student-1"), false);
});

test("returns null when no usable contact phone is stored", async () => {
  const { handler } = harness({ student: { additionalData: { phone: " " } } });
  assert.deepEqual(await handler(request), { phone: null });
});

test("rejects malformed and unexpected request fields", async () => {
  const { handler } = harness();
  await assert.rejects(handler({
    ...request,
    data: { ...request.data, role: "admin" },
  }), { code: "invalid-argument" });
  await assert.rejects(handler({
    ...request,
    data: { ...request.data, studentId: "../users/admin" },
  }), { code: "invalid-argument" });
});
