import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/course_model.dart';
class CourseRepository {
 CourseRepository({FirebaseFirestore? firestore}):_db=firestore??FirebaseFirestore.instance;
 final FirebaseFirestore _db;
 CollectionReference<Map<String,dynamic>> get _courses=>_db.collection('courses');
 CollectionReference<Map<String,dynamic>> get _enrollments=>_db.collection('enrollments');
 CollectionReference<Map<String,dynamic>> get _assignments=>_db.collection('course_assignments');
 Stream<List<CourseModel>> watchCourses({bool activeOnly=false})=>_courses.orderBy('name').snapshots().map((s)=>s.docs.map((d)=>CourseModel.fromMap(d.id,d.data())).where((c)=>!activeOnly||c.active).toList());
 Future<String> createCourse({required String name,required String code,required String description,required String gradeLevel}) async { _validate(name,code,gradeLevel);final now=DateTime.now();final ref=_courses.doc();await ref.set(CourseModel(id:ref.id,name:name,code:code,description:description,gradeLevel:gradeLevel,createdAt:now,updatedAt:now).toMap());return ref.id;}
 Future<void> updateCourse(CourseModel c) async {_validate(c.name,c.code,c.gradeLevel);final data=c.toMap();data.remove('createdAt');await _courses.doc(c.id).update({...data,'updatedAt':Timestamp.now()});}
 Future<void> setCourseActive(String id,bool active)=>_courses.doc(id).update({'active':active,'updatedAt':Timestamp.now()});
 Future<void> enrollStudent({required String studentId,required String courseId,required String className,required String section}) async {if([studentId,courseId,className,section].any((v)=>v.trim().isEmpty))throw ArgumentError('Student, course, class and section are required.');await _enrollments.doc('${studentId}_${courseId}').set({'studentId':studentId,'courseId':courseId,'class':className.trim(),'section':section.trim(),'active':true,'createdAt':Timestamp.now()},SetOptions(merge:true));}
 Future<void> removeEnrollment(String studentId,String courseId)=>_enrollments.doc('${studentId}_${courseId}').update({'active':false});
 Stream<List<Map<String,dynamic>>> watchStudentEnrollments(String studentId)=>_enrollments.where('studentId',isEqualTo:studentId).where('active',isEqualTo:true).snapshots().asyncMap((s) async {final list=<Map<String,dynamic>>[];for(final e in s.docs){final c=await _courses.doc(e.data()['courseId'] as String).get();if(c.exists)list.add({...e.data(),'course':c.data(),'courseId':c.id});}return list;});
 Future<void> assignTeacher({required String teacherId,required String courseId,required String className,required String section}) async {if([teacherId,courseId,className,section].any((v)=>v.trim().isEmpty))throw ArgumentError('Teacher, course, class and section are required.');await _assignments.doc('${teacherId}_${courseId}_${className}_${section}').set({'teacherId':teacherId,'courseId':courseId,'class':className.trim(),'section':section.trim(),'active':true,'createdAt':Timestamp.now()},SetOptions(merge:true));}
 void _validate(String n,String c,String g){if(n.trim().isEmpty||c.trim().isEmpty||g.trim().isEmpty)throw ArgumentError('Course name, code and grade level are required.');if(n.length>120||c.length>30||g.length>50)throw ArgumentError('Course fields exceed permitted length.');}
}