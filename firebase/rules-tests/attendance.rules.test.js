const {initializeTestEnvironment,assertSucceeds,assertFails}=require("@firebase/rules-unit-testing");
const {doc,setDoc,getDoc,updateDoc,deleteDoc,getDocs,query,collection,where,orderBy}=require("firebase/firestore");
const fs=require("fs"),path=require("path");
let env;
beforeAll(async()=>{env=await initializeTestEnvironment({projectId:"schoolapp-42aa5-attendance",firestore:{rules:fs.readFileSync(path.resolve(__dirname,"../../firestore.rules"),"utf8")}});});
afterAll(async()=>{if(env)await env.cleanup();});
beforeEach(async()=>{await env.clearFirestore();});
async function seed(){await env.withSecurityRulesDisabled(async c=>{const db=c.firestore();await setDoc(doc(db,"users/admin"),{role:"admin"});await setDoc(doc(db,"users/t1"),{role:"teacher"});await setDoc(doc(db,"users/t2"),{role:"teacher"});await setDoc(doc(db,"users/s1"),{role:"student"});await setDoc(doc(db,"users/s2"),{role:"student"});await setDoc(doc(db,"course_assignments/math_Grade9_A"),{teacherId:"t1",courseId:"math",class:"Grade9",section:"A",active:true,createdAt:new Date()});await setDoc(doc(db,"enrollments/s1_math"),{studentId:"s1",courseId:"math",class:"Grade9",section:"A",active:true,studentName:"Student One",rollNumber:"1",createdAt:new Date()});await setDoc(doc(db,"students/s1"),{fullName:"Student One",rollNumber:"1"});});}
const data=(over={})=>({studentId:"s1",courseId:"math",class:"Grade9",section:"A",dateKey:"2026-11-30",status:"present",markedBy:"t1",createdAt:new Date(),updatedAt:new Date(),...over});
test("assigned teacher creates; unrelated teacher fails",async()=>{await seed();const t=env.authenticatedContext("t1").firestore(),other=env.authenticatedContext("t2").firestore();await assertSucceeds(setDoc(doc(t,"attendance_records/s1_math_2026-11-30"),data()));await assertFails(setDoc(doc(other,"attendance_records/s1_math_2026-11-30"),data({markedBy:"t2"})));});
test("rejects malformed ID/status/date and extra fields",async()=>{await seed();const t=env.authenticatedContext("t1").firestore();await assertFails(setDoc(doc(t,"attendance_records/wrong"),data()));await assertFails(setDoc(doc(t,"attendance_records/s1_math_2026-11-30"),data({status:"holiday"})));await assertFails(setDoc(doc(t,"attendance_records/s1_math_2026-11-30"),data({dateKey:"30-11-2026"})));await assertFails(setDoc(doc(t,"attendance_records/s1_math_2026-11-30"),data({extra:true})));});
test("updates preserve record identity; teacher cannot delete",async()=>{await seed();await env.withSecurityRulesDisabled(async c=>setDoc(doc(c.firestore(),"attendance_records/s1_math_2026-11-30"),data()));const t=env.authenticatedContext("t1").firestore();await assertSucceeds(updateDoc(doc(t,"attendance_records/s1_math_2026-11-30"),{status:"late",markedBy:"t1",updatedAt:new Date()}));await assertFails(updateDoc(doc(t,"attendance_records/s1_math_2026-11-30"),{dateKey:"2026-12-01"}));await assertFails(deleteDoc(doc(t,"attendance_records/s1_math_2026-11-30")));});
test("attendance read scope is restricted to assigned teacher",async()=>{await seed();await env.withSecurityRulesDisabled(async c=>setDoc(doc(c.firestore(),"attendance_records/s1_math_2026-11-30"),data()));await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(),"attendance_records/s1_math_2026-11-30")));await assertFails(getDoc(doc(env.authenticatedContext("t2").firestore(),"attendance_records/s1_math_2026-11-30")));await assertSucceeds(getDoc(doc(env.authenticatedContext("t1").firestore(),"attendance_records/s1_math_2026-11-30")));});
test("teacher roster query is scoped to active assigned class and section; student profiles remain private",async()=>{await seed();const t1=env.authenticatedContext("t1").firestore(),t2=env.authenticatedContext("t2").firestore(),admin=env.authenticatedContext("admin").firestore();const rosterQuery=query(collection(t1,"enrollments"),where("courseId","==","math"),where("class","==","Grade9"),where("section","==","A"),where("active","==",true));const roster=await assertSucceeds(getDocs(rosterQuery));expect(roster.docs.map(d=>d.id)).toEqual(["s1_math"]);await assertFails(getDoc(doc(t1,"students/s1")));await assertSucceeds(getDoc(doc(admin,"students/s1")));const otherRoster=query(collection(t2,"enrollments"),where("courseId","==","math"),where("class","==","Grade9"),where("section","==","A"),where("active","==",true));await assertFails(getDocs(otherRoster));});
test("student can read only attendance records whose studentId matches their auth UID",async()=>{await seed();await env.withSecurityRulesDisabled(async c=>{const db=c.firestore();await setDoc(doc(db,"attendance_records/s1_math_2026-11-30"),data({markedBy:"t1"}));await setDoc(doc(db,"attendance_records/s2_math_2026-11-30"),data({studentId:"s2",markedBy:"t1"}));});const s1=env.authenticatedContext("s1").firestore(),s2=env.authenticatedContext("s2").firestore();await assertSucceeds(getDoc(doc(s1,"attendance_records/s1_math_2026-11-30")));await assertFails(getDoc(doc(s1,"attendance_records/s2_math_2026-11-30")));await assertFails(getDoc(doc(s2,"attendance_records/s1_math_2026-11-30")));});
test("admin only creates canonical teacher assignment IDs",async()=>{await seed();const admin=env.authenticatedContext("admin").firestore();const valid={teacherId:"t2",courseId:"science",class:"Grade9",section:"B",active:true,createdAt:new Date()};await assertSucceeds(setDoc(doc(admin,"course_assignments/science_Grade9_B"),valid));await assertFails(setDoc(doc(admin,"course_assignments/incorrect-id"),valid));});

// Integrity regression coverage for deterministic attendance/enrollment identity.
test("rejects attendance when enrollment is inactive or class/section does not match",async()=>{await seed();const t=env.authenticatedContext("t1").firestore();await env.withSecurityRulesDisabled(async c=>{await updateDoc(doc(c.firestore(),"enrollments/s1_math"),{active:false});});await assertFails(setDoc(doc(t,"attendance_records/s1_math_2026-11-30"),data()));await env.withSecurityRulesDisabled(async c=>{await updateDoc(doc(c.firestore(),"enrollments/s1_math"),{active:true,section:"B"});});await assertFails(setDoc(doc(t,"attendance_records/s1_math_2026-11-30"),data()));});
test("rejects forged markedBy and prevents teacher changes to enrollment identity",async()=>{await seed();const t=env.authenticatedContext("t1").firestore();await assertFails(setDoc(doc(t,"attendance_records/s1_math_2026-11-30"),data({markedBy:"t2"})));await env.withSecurityRulesDisabled(async c=>setDoc(doc(c.firestore(),"attendance_records/s1_math_2026-11-30"),data()));await assertFails(updateDoc(doc(t,"attendance_records/s1_math_2026-11-30"),{studentId:"s2",markedBy:"t1",updatedAt:new Date()}));});
test("admin attendance create is also bound to the signed-in marker UID",async()=>{await seed();const admin=env.authenticatedContext("admin").firestore();await assertSucceeds(setDoc(doc(admin,"attendance_records/s1_math_2026-11-30"),data({markedBy:"admin"})));await assertFails(setDoc(doc(admin,"attendance_records/s1_math_2026-12-01"),data({dateKey:"2026-12-01",markedBy:"t1"})));});

test("admin student report query returns only the selected student's inclusive date range",async()=>{
  await seed();
  await env.withSecurityRulesDisabled(async c=>{
    const db=c.firestore();
    await setDoc(doc(db,"attendance_records/s1_math_2026-10-31"),data({dateKey:"2026-10-31"}));
    await setDoc(doc(db,"attendance_records/s1_math_2026-11-01"),data({dateKey:"2026-11-01"}));
    await setDoc(doc(db,"attendance_records/s1_math_2026-11-30"),data({dateKey:"2026-11-30"}));
    await setDoc(doc(db,"attendance_records/s1_math_2026-12-01"),data({dateKey:"2026-12-01"}));
    await setDoc(doc(db,"attendance_records/s2_math_2026-11-15"),data({studentId:"s2",dateKey:"2026-11-15"}));
  });
  const admin=env.authenticatedContext("admin").firestore();
  const reportQuery=query(
    collection(admin,"attendance_records"),
    where("studentId","==","s1"),
    where("dateKey",">=","2026-11-01"),
    where("dateKey","<=","2026-11-30"),
    orderBy("dateKey","desc")
  );
  const result=await assertSucceeds(getDocs(reportQuery));
  expect(result.docs.map(d=>d.id)).toEqual([
    "s1_math_2026-11-30",
    "s1_math_2026-11-01"
  ]);
});
