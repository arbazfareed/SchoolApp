const test = require("node:test");
const assert = require("node:assert/strict");
const {
  updateTeacherProfileHandler,
  setTeacherAccountDisabledHandler,
  normalizeTeacherProfileUpdate,
} = require("../src/teacher_management");

function harness({ role = "admin", profileRole = "teacher", updateFails = false } = {}) {
  const calls = { authUpdates: [], profileUpdates: [], authUser: { uid: "teacher-uid", displayName: "Old Name", disabled: false } };
  const profile = {
    uid: "teacher-uid", role: profileRole, fullName: "Old Name",
    additionalData: { subject: "Science", phone: "123" },
  };
  const ref = {
    async get() { return { exists: true, data: () => profile }; },
    async update(data) {
      if (updateFails) throw new Error("Firestore unavailable");
      calls.profileUpdates.push(data);
      Object.assign(profile, data);
    },
  };
  const firestore = {
    doc(path) {
      if (path === "users/admin-uid") return { async get() { return { exists: true, data: () => ({ role }) }; } };
      if (path === "users/teacher-doc") return ref;
      throw new Error("Unexpected document " + path);
    },
    collection() { throw new Error("Unexpected legacy lookup"); },
  };
  const auth = {
    async getUser(uid) { assert.equal(uid, "teacher-uid"); return { ...calls.authUser }; },
    async updateUser(uid, data) {
      assert.equal(uid, "teacher-uid");
      calls.authUpdates.push(data);
      Object.assign(calls.authUser, data);
    },
  };
  const dependencies = { firestore, auth, serverTimestamp: () => "SERVER_TIME" };
  return {
    calls, profile,
    update: updateTeacherProfileHandler(dependencies),
    setDisabled: setTeacherAccountDisabledHandler(dependencies),
  };
}

const base = { auth: { uid: "admin-uid" } };

test("profile editing requires an authenticated admin", async () => {
  const { update } = harness({ role: "teacher" });
  await assert.rejects(update({ ...base, data: { teacherDocumentId: "teacher-doc", fullName: "New Name" } }), { code: "permission-denied" });
  await assert.rejects(update({ data: { teacherDocumentId: "teacher-doc", fullName: "New Name" } }), { code: "unauthenticated" });
});

test("profile editing updates only allowed teacher fields and preserves existing extra data", async () => {
  const { update, calls, profile } = harness();
  await update({ ...base, data: { teacherDocumentId: "teacher-doc", fullName: "New Name", subject: "Math", phone: "" } });
  assert.equal(calls.authUpdates[0].displayName, "New Name");
  assert.equal(calls.profileUpdates[0].fullName, "New Name");
  assert.deepEqual(profile.additionalData, { subject: "Math", phone: "", });
  assert.equal(profile.role, "teacher");
});

test("profile editing rejects role, email and unknown fields", async () => {
  for (const extra of [{ role: "admin" }, { email: "other@example.com" }, { uid: "attacker" }]) {
    assert.throws(() => normalizeTeacherProfileUpdate({ fullName: "Valid Name", ...extra }), { code: "invalid-argument" });
  }
});

test("profile editing rolls back Auth display name if Firestore write fails", async () => {
  const { update, calls } = harness({ updateFails: true });
  await assert.rejects(update({ ...base, data: { teacherDocumentId: "teacher-doc", fullName: "New Name" } }), { code: "internal" });
  assert.deepEqual(calls.authUpdates, [{ displayName: "New Name" }, { displayName: "Old Name" }]);
});

test("account disable/reactivate changes Firebase Auth and profile status", async () => {
  const { setDisabled, calls, profile } = harness();
  const disabled = await setDisabled({ ...base, data: { teacherDocumentId: "teacher-doc", disabled: true } });
  assert.equal(disabled.disabled, true);
  assert.deepEqual(calls.authUpdates[0], { disabled: true });
  assert.equal(profile.accountDisabled, true);
  assert.equal(profile.accountStatusUpdatedAt, "SERVER_TIME");
  await setDisabled({ ...base, data: { teacherDocumentId: "teacher-doc", disabled: false } });
  assert.equal(profile.accountDisabled, false);
});

test("account status changes reject non-boolean values and protected fields", async () => {
  const { setDisabled } = harness();
  await assert.rejects(setDisabled({ ...base, data: { teacherDocumentId: "teacher-doc", disabled: "yes" } }), { code: "invalid-argument" });
  await assert.rejects(setDisabled({ ...base, data: { teacherDocumentId: "teacher-doc", disabled: true, role: "admin" } }), { code: "invalid-argument" });
});

test("account status changes roll back Auth state if Firestore update fails", async () => {
  const { setDisabled, calls } = harness({ updateFails: true });
  await assert.rejects(setDisabled({ ...base, data: { teacherDocumentId: "teacher-doc", disabled: true } }), { code: "internal" });
  assert.deepEqual(calls.authUpdates, [{ disabled: true }, { disabled: false }]);
});

test("both operations reject missing or non-teacher profiles", async () => {
  const { update, setDisabled } = harness({ profileRole: "student" });
  await assert.rejects(update({ ...base, data: { teacherDocumentId: "teacher-doc", fullName: "New Name" } }), { code: "not-found" });
  await assert.rejects(setDisabled({ ...base, data: { teacherDocumentId: "teacher-doc", disabled: true } }), { code: "not-found" });
});
