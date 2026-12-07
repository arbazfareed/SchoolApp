const test = require("node:test");
const assert = require("node:assert/strict");
const { reconcileSchedulesForAssignment } = require("../src/schedule_reconciliation");

function harness(seed) {
  const records = new Map(Object.entries(seed));
  const commits = [];
  const firestore = {
    collection(name) {
      const filters = [];
      const query = {
        where(field, _operator, value) { filters.push([field, value]); return query; },
        async get() {
          const docs = [];
          for (const [path, data] of records.entries()) {
            if (!path.startsWith(name + "/")) continue;
            if (filters.every(([field, value]) => data[field] === value)) {
              docs.push({ id: path.slice(name.length + 1), ref: { path }, data: () => data });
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
        update(ref, data) { writes.push([ref.path, data]); },
        async commit() {
          commits.push(writes.length);
          for (const [path, data] of writes) records.set(path, { ...records.get(path), ...data });
        },
      };
    },
  };
  return { firestore, records, commits };
}

const assignment = {
  courseId: "science", class: "Grade 9", section: "A",
  teacherId: "teacher-new", active: true,
};

function seed() {
  return {
    "class_schedules/old-teacher": {
      ...assignment, teacherId: "teacher-old", active: true,
    },
    "class_schedules/current-teacher": { ...assignment, active: true },
    "class_schedules/other-section": {
      ...assignment, section: "B", teacherId: "teacher-old", active: true,
    },
    "class_schedules/already-inactive": {
      ...assignment, teacherId: "teacher-old", active: false,
    },
  };
}

test("teacher reassignment deactivates only periods belonging to the previous teacher", async () => {
  const { firestore, records } = harness(seed());
  const count = await reconcileSchedulesForAssignment({ firestore, assignment });
  assert.equal(count, 1);
  assert.equal(records.get("class_schedules/old-teacher").active, false);
  assert.equal(records.get("class_schedules/current-teacher").active, true);
  assert.equal(records.get("class_schedules/other-section").active, true);
  assert.equal(records.get("class_schedules/already-inactive").active, false);
});

test("deactivating an assignment closes all its active periods but preserves history", async () => {
  const { firestore, records } = harness(seed());
  const count = await reconcileSchedulesForAssignment({
    firestore, assignment: { ...assignment, active: false },
  });
  assert.equal(count, 2);
  assert.equal(records.get("class_schedules/old-teacher").active, false);
  assert.equal(records.get("class_schedules/current-teacher").active, false);
  assert.equal(records.get("class_schedules/other-section").active, true);
});

test("retries are idempotent", async () => {
  const { firestore, records, commits } = harness(seed());
  await reconcileSchedulesForAssignment({ firestore, assignment: { ...assignment, active: false } });
  const second = await reconcileSchedulesForAssignment({ firestore, assignment: { ...assignment, active: false } });
  assert.equal(second, 0);
  assert.deepEqual(commits, [2]);
});
