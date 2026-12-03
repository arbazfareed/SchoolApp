const test = require("node:test");
const assert = require("node:assert/strict");
const { createTeacherAccountHandler } = require("../src/teacher_accounts");

function harness({ callerRole = "admin", profileWriteFails = false, directProfileExists = true, legacyCallerRole = null } = {}) {
  const calls = { created: [], deleted: [], profile: null };
  const auth = {
    async createUser(data) {
      calls.created.push(data);
      return { uid: "new-teacher-uid" };
    },
    async deleteUser(uid) { calls.deleted.push(uid); },
  };
  const firestore = {
    collection(name) {
      assert.equal(name, "users");
      return {
        where(field, operator, value) {
          assert.equal(field, "uid");
          assert.equal(operator, "==");
          assert.equal(value, "admin-uid");
          return {
            limit(count) {
              assert.equal(count, 1);
              return {
                async get() {
                  if (legacyCallerRole === null) return { empty: true, docs: [] };
                  return {
                    empty: false,
                    docs: [{ data: () => ({ role: legacyCallerRole, uid: "admin-uid" }) }],
                  };
                },
              };
            },
          };
        },
      };
    },
    doc(path) {
      if (path === "users/admin-uid") {
        return { async get() { return { exists: directProfileExists && callerRole !== null, data: () => ({ role: callerRole }) }; } };
      }
      return {
        async create(data) {
          if (profileWriteFails) throw new Error("Firestore unavailable");
          calls.profile = data;
        },
      };
    },
  };
  return {
    calls,
    handler: createTeacherAccountHandler({
      auth, firestore, serverTimestamp: () => "SERVER_TIMESTAMP",
    }),
  };
}

const validRequest = {
  auth: { uid: "admin-uid" },
  data: {
    fullName: "Teacher Example",
    email: " TEACHER@EXAMPLE.COM ",
    temporaryPassword: "TempPass123",
    phone: "+92 300 0000000",
    subject: "Mathematics",
  },
};

test("rejects callers without authentication", async () => {
  const { handler } = harness();
  await assert.rejects(handler({ data: validRequest.data }), { code: "unauthenticated" });
});

test("rejects non-admin callers before creating an Auth account", async () => {
  const { handler, calls } = harness({ callerRole: "teacher" });
  await assert.rejects(handler(validRequest), { code: "permission-denied" });
  assert.equal(calls.created.length, 0);
});

test("authorizes legacy admin profiles whose document ID is not the Auth UID", async () => {
  const { handler, calls } = harness({
    directProfileExists: false,
    legacyCallerRole: "admin",
  });
  const result = await handler(validRequest);
  assert.equal(result.uid, "new-teacher-uid");
  assert.equal(calls.created.length, 1);
});

test("rejects missing admin profiles", async () => {
  const { handler } = harness({ callerRole: null });
  await assert.rejects(handler(validRequest), { code: "permission-denied" });
});

test("validates name, email and temporary password before account creation", async () => {
  const { handler, calls } = harness();
  for (const patch of [
    { fullName: "A" },
    { email: "not-an-email" },
    { temporaryPassword: "short" },
  ]) {
    await assert.rejects(handler({ ...validRequest, data: { ...validRequest.data, ...patch } }),
      { code: "invalid-argument" });
  }
  assert.equal(calls.created.length, 0);
});

test("rejects a client-supplied role field instead of trusting it", async () => {
  const { handler, calls } = harness();
  await assert.rejects(
    handler({ ...validRequest, data: { ...validRequest.data, role: "admin" } }),
    { code: "invalid-argument" },
  );
  assert.equal(calls.created.length, 0);
});

test("creates an Auth account and matching teacher profile with a fixed teacher role", async () => {
  const { handler, calls } = harness();
  const result = await handler(validRequest);
  assert.deepEqual(result, {
    uid: "new-teacher-uid",
    email: "teacher@example.com",
    fullName: "Teacher Example",
  });
  assert.equal(calls.created[0].email, "teacher@example.com");
  assert.equal(calls.created[0].emailVerified, false);
  assert.equal(calls.profile.uid, "new-teacher-uid");
  assert.equal(calls.profile.role, "teacher");
  assert.equal(calls.profile.createdAt, "SERVER_TIMESTAMP");
  assert.deepEqual(calls.profile.additionalData, {
    phone: "+92 300 0000000",
    subject: "Mathematics",
  });
});

test("rolls back the Auth account if the Firestore profile write fails", async () => {
  const { handler, calls } = harness({ profileWriteFails: true });
  await assert.rejects(handler(validRequest), { code: "internal" });
  assert.deepEqual(calls.deleted, ["new-teacher-uid"]);
});
