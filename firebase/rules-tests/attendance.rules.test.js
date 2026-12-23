const {initializeTestEnvironment,assertSucceeds,assertFails}=require("@firebase/rules-unit-testing");
const {doc,setDoc,getDoc,updateDoc,deleteDoc,getDocs,query,collection,where,orderBy}=require("firebase/firestore");
const fs=require("fs"),path=require("path");
let env;
beforeAll(async()=>{env=await initializeTestEnvironment({projectId:"schoolapp-42aa5-attendance",firestore:{rules:fs.readFileSync(path.resolve(__dirname,"../../firestore.rules"),"utf8")}});});
afterAll(async()=>{if(env)await env.cleanup();});
beforeEach(async()=>{await env.clearFirestore();});
async function seed(){await env.withSecurityRulesDisabled(async c=>{const db=c.firestore();await setDoc(doc(db,"users/admin"),{role:"admin"});await setDoc(doc(db,"users/t1"),{role:"teacher"});await setDoc(doc(db,"users/t2"),{role:"teacher"});await setDoc(doc(db,"users/s1"),{role:"student"});await setDoc(doc(db,"users/s2"),{role:"student"});await setDoc(doc(db,"student_auth_links/s1"),{studentId:"s1",linkedAt:new Date(),linkedBy:"admin"});await setDoc(doc(db,"student_auth_links/s2"),{studentId:"s2",linkedAt:new Date(),linkedBy:"admin"});await setDoc(doc(db,"course_assignments/math_Grade9_A"),{teacherId:"t1",courseId:"math",class:"Grade9",section:"A",active:true,createdAt:new Date()});await setDoc(doc(db,"enrollments/s1_math"),{studentId:"s1",courseId:"math",class:"Grade9",section:"A",active:true,studentName:"Student One",rollNumber:"1",createdAt:new Date()});await setDoc(doc(db,"students/s1"),{fullName:"Student One",rollNumber:"1"});});}
const data=(over={})=>({studentId:"s1",courseId:"math",class:"Grade9",section:"A",dateKey:"2026-11-30",status:"present",markedBy:"t1",createdAt:new Date(),updatedAt:new Date(),...over});
test("assigned teacher creates; unrelated teacher fails",async()=>{await seed();const t=env.authenticatedContext("t1").firestore(),other=env.authenticatedContext("t2").firestore();await assertSucceeds(setDoc(doc(t,"attendance_records/s1_math_2026-11-30"),data()));await assertFails(setDoc(doc(other,"attendance_records/s1_math_2026-11-30"),data({markedBy:"t2"})));});
test("rejects malformed ID/status/date and extra fields",async()=>{await seed();const t=env.authenticatedContext("t1").firestore();await assertFails(setDoc(doc(t,"attendance_records/wrong"),data()));await assertFails(setDoc(doc(t,"attendance_records/s1_math_2026-11-30"),data({status:"holiday"})));await assertFails(setDoc(doc(t,"attendance_records/s1_math_2026-11-30"),data({dateKey:"30-11-2026"})));await assertFails(setDoc(doc(t,"attendance_records/s1_math_2026-11-30"),data({extra:true})));});
test("validates real calendar dates including leap years",async()=>{await seed();const t=env.authenticatedContext("t1").firestore();await assertFails(setDoc(doc(t,"attendance_records/s1_math_2026-02-30"),data({dateKey:"2026-02-30"})));await assertFails(setDoc(doc(t,"attendance_records/s1_math_2026-13-01"),data({dateKey:"2026-13-01"})));await assertFails(setDoc(doc(t,"attendance_records/s1_math_2025-02-29"),data({dateKey:"2025-02-29"})));await assertSucceeds(setDoc(doc(t,"attendance_records/s1_math_2024-02-29"),data({dateKey:"2024-02-29"})));await assertSucceeds(setDoc(doc(t,"attendance_records/s1_math_2026-04-30"),data({dateKey:"2026-04-30"})));await assertFails(setDoc(doc(t,"attendance_records/s1_math_2026-04-31"),data({dateKey:"2026-04-31"})));});
test("updates preserve record identity; teacher cannot delete",async()=>{await seed();await env.withSecurityRulesDisabled(async c=>setDoc(doc(c.firestore(),"attendance_records/s1_math_2026-11-30"),data()));const t=env.authenticatedContext("t1").firestore();await assertSucceeds(updateDoc(doc(t,"attendance_records/s1_math_2026-11-30"),{status:"late",markedBy:"t1",updatedAt:new Date()}));await assertFails(updateDoc(doc(t,"attendance_records/s1_math_2026-11-30"),{dateKey:"2026-12-01"}));await assertFails(deleteDoc(doc(t,"attendance_records/s1_math_2026-11-30")));});
test("attendance read scope is restricted to assigned teacher",async()=>{await seed();await env.withSecurityRulesDisabled(async c=>setDoc(doc(c.firestore(),"attendance_records/s1_math_2026-11-30"),data()));await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(),"attendance_records/s1_math_2026-11-30")));await assertFails(getDoc(doc(env.authenticatedContext("t2").firestore(),"attendance_records/s1_math_2026-11-30")));await assertSucceeds(getDoc(doc(env.authenticatedContext("t1").firestore(),"attendance_records/s1_math_2026-11-30")));});
test("teacher roster query is scoped to active assigned class and section; student profiles remain private",async()=>{await seed();const t1=env.authenticatedContext("t1").firestore(),t2=env.authenticatedContext("t2").firestore(),admin=env.authenticatedContext("admin").firestore();const rosterQuery=query(collection(t1,"enrollments"),where("courseId","==","math"),where("class","==","Grade9"),where("section","==","A"),where("active","==",true));const roster=await assertSucceeds(getDocs(rosterQuery));expect(roster.docs.map(d=>d.id)).toEqual(["s1_math"]);await assertFails(getDoc(doc(t1,"students/s1")));await assertSucceeds(getDoc(doc(admin,"students/s1")));const otherRoster=query(collection(t2,"enrollments"),where("courseId","==","math"),where("class","==","Grade9"),where("section","==","A"),where("active","==",true));await assertFails(getDocs(otherRoster));});
test("student attendance reads resolve through the admin-managed UID mapping",async()=>{await seed();await env.withSecurityRulesDisabled(async c=>{const db=c.firestore();await setDoc(doc(db,"attendance_records/s1_math_2026-11-30"),data({markedBy:"t1"}));await setDoc(doc(db,"attendance_records/s2_math_2026-11-30"),data({studentId:"s2",markedBy:"t1"}));});const s1=env.authenticatedContext("s1").firestore(),s2=env.authenticatedContext("s2").firestore();await assertSucceeds(getDoc(doc(s1,"student_auth_links/s1")));await assertFails(getDoc(doc(s1,"student_auth_links/s2")));await assertSucceeds(getDoc(doc(s1,"attendance_records/s1_math_2026-11-30")));await assertFails(getDoc(doc(s1,"attendance_records/s2_math_2026-11-30")));await assertFails(getDoc(doc(s2,"attendance_records/s1_math_2026-11-30")));const ownQuery=query(collection(s1,"attendance_records"),where("studentId","==","s1"),orderBy("dateKey","desc"));const ownRows=await assertSucceeds(getDocs(ownQuery));expect(ownRows.docs.map(d=>d.id)).toEqual(["s1_math_2026-11-30"]);const crossQuery=query(collection(s1,"attendance_records"),where("studentId","==","s2"));await assertFails(getDocs(crossQuery));});
test("only administrators can create student auth links and links target real student accounts",async()=>{await seed();const admin=env.authenticatedContext("admin").firestore(),student=env.authenticatedContext("s1").firestore();const link={studentId:"s1",linkedAt:new Date(),linkedBy:"admin"};await assertSucceeds(setDoc(doc(admin,"student_auth_links/s1"),link));await assertFails(setDoc(doc(student,"student_auth_links/s2"),{studentId:"s2",linkedAt:new Date(),linkedBy:"s1"}));await assertFails(setDoc(doc(admin,"student_auth_links/teacher"),{studentId:"s1",linkedAt:new Date(),linkedBy:"admin"}));await assertFails(setDoc(doc(admin,"student_auth_links/s1"),{studentId:"missing",linkedAt:new Date(),linkedBy:"admin"}));});
test("admin only creates canonical teacher assignment IDs",async()=>{await seed();await env.withSecurityRulesDisabled(async c=>{const db=c.firestore();await setDoc(doc(db,"courses/science"),{name:"Science",code:"SCI",description:"",gradeLevel:"Grade9",active:true,createdAt:new Date(),updatedAt:new Date()});await setDoc(doc(db,"school_classes/Grade9"),{className:"Grade9",sections:["A","B"],active:true,createdAt:new Date(),updatedAt:new Date()});});const admin=env.authenticatedContext("admin").firestore();const valid={teacherId:"t2",courseId:"science",class:"Grade9",section:"B",active:true,createdAt:new Date()};await assertSucceeds(setDoc(doc(admin,"course_assignments/science_Grade9_B"),valid));await assertFails(setDoc(doc(admin,"course_assignments/incorrect-id"),valid));});


test("admin class attendance report queries enforce inclusive date and class/section scope",async()=>{
  await seed();
  await env.withSecurityRulesDisabled(async c=>{
    const db=c.firestore();
    const rows=[
      ["s1_math_2026-10-31",data({dateKey:"2026-10-31"})],
      ["s1_math_2026-11-01",data({dateKey:"2026-11-01"})],
      ["s1_math_2026-11-15",data({dateKey:"2026-11-15"})],
      ["s1_math_2026-11-30",data({dateKey:"2026-11-30",status:"late"})],
      ["s1_math_2026-12-01",data({dateKey:"2026-12-01"})],
      ["s1_science_2026-11-15",data({courseId:"science",dateKey:"2026-11-15"})],
      ["s2_math_2026-11-15",data({studentId:"s2",dateKey:"2026-11-15"})],
    ];
    for(const [id,record] of rows) await setDoc(doc(db,"attendance_records/"+id),record);
    await setDoc(doc(db,"attendance_records/s1_math_2026-11-15-B"),data({dateKey:"2026-11-15",section:"B"}));
    await setDoc(doc(db,"attendance_records/s1_math_2026-11-16-other-class"),data({dateKey:"2026-11-16",class:"Grade10"}));
  });
  const admin=env.authenticatedContext("admin").firestore();
  const sectionQuery=query(
    collection(admin,"attendance_records"),
    where("class","==","Grade9"),
    where("section","==","A"),
    where("dateKey",">=","2026-11-01"),
    where("dateKey","<=","2026-11-30"),
    orderBy("dateKey")
  );
  const sectionRows=await assertSucceeds(getDocs(sectionQuery));
  expect(sectionRows.docs.map(d=>d.id)).toEqual([
    "s1_math_2026-11-01",
    "s1_math_2026-11-15",
    "s1_science_2026-11-15",
    "s2_math_2026-11-15",
    "s1_math_2026-11-30"
  ]);
  const allSectionsQuery=query(
    collection(admin,"attendance_records"),
    where("class","==","Grade9"),
    where("dateKey",">=","2026-11-01"),
    where("dateKey","<=","2026-11-30"),
    orderBy("dateKey")
  );
  const allSectionsRows=await assertSucceeds(getDocs(allSectionsQuery));
  expect(allSectionsRows.docs.map(d=>d.id)).toEqual([
    "s1_math_2026-11-01",
    "s1_math_2026-11-15",
    "s1_science_2026-11-15",
    "s2_math_2026-11-15",
    "s1_math_2026-11-15-B",
    "s1_math_2026-11-30"
  ]);
  const courseScopedQuery=query(
    collection(admin,"attendance_records"),
    where("class","==","Grade9"),
    where("section","==","A"),
    where("courseId","==","math"),
    where("dateKey",">=","2026-11-01"),
    where("dateKey","<=","2026-11-30"),
    orderBy("dateKey")
  );
  const courseRows=await assertSucceeds(getDocs(courseScopedQuery));
  expect(courseRows.docs.map(d=>d.id)).toEqual([
    "s1_math_2026-11-01",
    "s1_math_2026-11-15",
    "s2_math_2026-11-15",
    "s1_math_2026-11-30"
  ]);
});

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

test("absence call follow-ups are admin-only and preserve student/date identity",async()=>{
  await seed();
  const admin=env.authenticatedContext("admin").firestore();
  const student=env.authenticatedContext("s1").firestore();
  const path="absence_followups/s1_2026-11-30";
  const record={studentId:"s1",class:"Grade9",section:"A",dateKey:"2026-11-30",called:true,reason:"Parent reported fever",calledAt:new Date(),calledBy:"admin",createdAt:new Date(),updatedAt:new Date()};
  await assertSucceeds(setDoc(doc(admin,path),record));
  await assertFails(getDoc(doc(student,path)));
  await assertFails(setDoc(doc(student,"absence_followups/s2_2026-11-30"),{...record,studentId:"s2",calledBy:"s1"}));
  await assertSucceeds(updateDoc(doc(admin,path),{reason:"Parent confirmed fever",called:true,calledAt:new Date(),calledBy:"admin",updatedAt:new Date()}));
  await assertFails(updateDoc(doc(admin,path),{studentId:"s2"}));
});

test("completed course keeps historical attendance readable but prevents new teacher writes",async()=>{
  await seed();
  await env.withSecurityRulesDisabled(async c=>{
    const db=c.firestore();
    await setDoc(doc(db,"courses/math"),{name:"Mathematics",code:"MATH",description:"",gradeLevel:"Grade9",active:false,createdAt:new Date(),updatedAt:new Date()});
    await setDoc(doc(db,"attendance_records/s1_math_2026-11-30"),data());
    await updateDoc(doc(db,"enrollments/s1_math"),{active:false});
    await updateDoc(doc(db,"course_assignments/math_Grade9_A"),{active:false});
  });
  const student=env.authenticatedContext("s1").firestore();
  const teacher=env.authenticatedContext("t1").firestore();
  const admin=env.authenticatedContext("admin").firestore();

  // Historical data remains available to its linked student and administrators.
  await assertSucceeds(getDoc(doc(student,"attendance_records/s1_math_2026-11-30")));
  const studentHistory=await assertSucceeds(getDocs(query(
    collection(student,"attendance_records"),
    where("studentId","==","s1"),
    orderBy("dateKey","desc")
  )));
  expect(studentHistory.docs.map(d=>d.id)).toEqual(["s1_math_2026-11-30"]);
  await assertSucceeds(getDoc(doc(admin,"attendance_records/s1_math_2026-11-30")));

  // Completion closes teacher access and all new/edited attendance writes.
  await assertFails(getDoc(doc(teacher,"attendance_records/s1_math_2026-11-30")));
  await assertFails(setDoc(
    doc(teacher,"attendance_records/s1_math_2026-12-01"),
    data({dateKey:"2026-12-01"})
  ));
  await assertFails(updateDoc(
    doc(teacher,"attendance_records/s1_math_2026-11-30"),
    {status:"late",markedBy:"t1",updatedAt:new Date()}
  ));
  await assertFails(deleteDoc(doc(student,"attendance_records/s1_math_2026-11-30")));
});
