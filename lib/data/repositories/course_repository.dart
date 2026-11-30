import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/course_model.dart';

class CourseRepository {
  CourseRepository({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _courses => _db.collection('courses');
  CollectionReference<Map<String, dynamic>> get _enrollments => _db.collection('enrollments');
  CollectionReference<Map<String, dynamic>> get _assignments => _db.collection('course_assignments');

  Stream<List<CourseModel>> watchCourses({bool activeOnly = false}) =>
      _courses.orderBy('name').snapshots().map((s) => s.docs.map((d) => CourseModel.fromMap(d.id, d.data())).where((c) => !activeOnly || c.active).toList());

  Future<String> createCourse({required String name,required String code,required String description,required String gradeLevel}) async {
    _validate(name,code,gradeLevel); final now=DateTime.now(); final ref=_courses.doc();
    await ref.set(CourseModel(id:ref.id,name:name,code:code,description:description,gradeLevel:gradeLevel,createdAt:now,updatedAt:now).toMap());return ref.id;
  }
  Future<void> updateCourse(CourseModel c) async {_validate(c.name,c.code,c.gradeLevel);final data=c.toMap()..remove('createdAt');await _courses.doc(c.id).update({...data,'updatedAt':Timestamp.now()});}
  Future<void> setCourseActive(String id,bool active)=>_courses.doc(id).update({'active':active,'updatedAt':Timestamp.now()});

  /// Admin enrollment stores minimal display data so teachers can view a roster
  /// through scoped enrollment reads without permission to read student profiles.
  Future<void> enrollStudent({required String studentId,required String courseId,required String className,required String section}) async {
    if([studentId,courseId,className,section].any((v)=>v.trim().isEmpty))throw ArgumentError('Student, course, class and section are required.');
    final student=await _db.collection('students').doc(studentId).get();
    if(!student.exists)throw StateError('Student not found.');
    final data=student.data()!;
    await _enrollments.doc('${studentId}_${courseId}').set({
      'studentId':studentId,'courseId':courseId,'class':className.trim(),'section':section.trim(),
      'studentName':(data['fullName'] as String? ?? '').trim(),'rollNumber':(data['rollNumber'] as String? ?? '').trim(),
      'active':true,'createdAt':Timestamp.now(),
    },SetOptions(merge:true));
  }
  Future<void> removeEnrollment(String studentId,String courseId)=>_enrollments.doc('${studentId}_${courseId}').update({'active':false});

  /// Stream active assignment documents owned by the signed-in teacher.
  Stream<List<Map<String,dynamic>>> watchTeacherAssignments(String teacherId)=>
      _assignments.where('teacherId',isEqualTo:teacherId).where('active',isEqualTo:true).snapshots()
      .map((s)=>s.docs.map((d)=>{...d.data(),'id':d.id}).toList());

  /// Roster is read from scoped enrollment records; student profile collection remains admin-only.
  Stream<List<Map<String,dynamic>>> watchAssignedRoster({required String courseId,required String className,required String section})=>
      _enrollments.where('courseId',isEqualTo:courseId).where('class',isEqualTo:className).where('section',isEqualTo:section).where('active',isEqualTo:true).snapshots()
      .map((s)=>s.docs.map((d)=>{...d.data(),'id':d.id}).toList());

  Stream<List<Map<String,dynamic>>> watchStudentEnrollments(String studentId)=>
      _enrollments.where('studentId',isEqualTo:studentId).where('active',isEqualTo:true).snapshots().asyncMap((s) async {
        final list=<Map<String,dynamic>>[];for(final e in s.docs){final c=await _courses.doc(e.data()['courseId'] as String).get();if(c.exists)list.add({...e.data(),'course':c.data(),'courseId':c.id});}return list;
      });

  /// Assignment ID matches canonical Firestore Rules ID course_class_section.
  Future<void> assignTeacher({required String teacherId,required String courseId,required String className,required String section}) async {
    if([teacherId,courseId,className,section].any((v)=>v.trim().isEmpty))throw ArgumentError('Teacher, course, class and section are required.');
    final cls=className.trim(), sec=section.trim(), id='${courseId}_${cls}_${sec}';
    await _assignments.doc(id).set({'teacherId':teacherId.trim(),'courseId':courseId.trim(),'class':cls,'section':sec,'active':true,'createdAt':Timestamp.now()},SetOptions(merge:true));
  }
  void _validate(String n,String c,String g){if(n.trim().isEmpty||c.trim().isEmpty||g.trim().isEmpty)throw ArgumentError('Course name, code and grade level are required.');if(n.length>120||c.length>30||g.length>50)throw ArgumentError('Course fields exceed permitted length.');}
}
