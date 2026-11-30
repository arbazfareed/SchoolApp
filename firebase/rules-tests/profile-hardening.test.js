const { initializeTestEnvironment, assertSucceeds, assertFails } = require("@firebase/rules-unit-testing");
const { doc, setDoc, updateDoc } = require("firebase/firestore");
const fs = require("fs");
const path = require("path");

let env;
const projectId = "schoolapp-42aa5-profile-hardening";
beforeAll(async () => {
  env = await initializeTestEnvironment({ projectId, firestore: { rules: fs.readFileSync(path.resolve(__dirname, "../../firestore.rules"), "utf8") } });
});
afterAll(async () => { if (env) await env.cleanup(); });
beforeEach(async () => { await env.clearFirestore(); });
async function seed(uid, role) {
  await env.withSecurityRulesDisabled(async ctx => setDoc(doc(ctx.firestore(), "users", uid), {
    fullName: uid, email: uid+"@example.com", role, createdAt: new Date()
  }));
}

test("self profile cannot change role, email, creation timestamp or unknown fields", async () => {
  await seed("s1", "student");
  const db = env.authenticatedContext("s1", {email:"s1@example.com"}).firestore();
  await assertFails(updateDoc(doc(db,"users/s1"), {role:"admin"}));
  await assertFails(updateDoc(doc(db,"users/s1"), {email:"changed@example.com"}));
  await assertFails(updateDoc(doc(db,"users/s1"), {createdAt:new Date(0)}));
  await assertFails(updateDoc(doc(db,"users/s1"), {privilegedFlag:true}));
  await assertSucceeds(updateDoc(doc(db,"users/s1"), {fullName:"Updated"}));
});

test("admin cannot change immutable email or creation time or add arbitrary fields", async () => {
  await seed("admin", "admin"); await seed("target", "teacher");
  const db = env.authenticatedContext("admin").firestore();
  await assertFails(updateDoc(doc(db,"users/target"), {email:"other@example.com"}));
  await assertFails(updateDoc(doc(db,"users/target"), {createdAt:new Date(0)}));
  await assertFails(updateDoc(doc(db,"users/target"), {privilegedFlag:true}));
  await assertFails(updateDoc(doc(db,"users/target"), {role:"root"}));
  await assertSucceeds(updateDoc(doc(db,"users/target"), {role:"student"}));
});

test("non-admin cannot update another profile", async () => {
  await seed("s1","student"); await seed("s2","student");
  const db = env.authenticatedContext("s1",{email:"s1@example.com"}).firestore();
  await assertFails(updateDoc(doc(db,"users/s2"), {fullName:"Intrusion"}));
});
