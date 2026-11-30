import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/course_model.dart';

class CourseRepository {
  CourseRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _courses => _db.collection('courses');
  CollectionReference<Map<String, dynamic>> get _enrollments => _db.collection('enrollments');
  CollectionReference<Map<String, dynamic>> get _assignments => _db.collection('course_assignments');

  Stream<List<CourseModel>> watchCourses({bool activeOnly = false}) =>
      _courses.orderBy('name').snapshots().map((snapshot) => snapshot.docs
          .map((doc) => CourseModel.fromMap(doc.id, doc.data()))
          .where((course) => !activeOnly || course.active)
          .toList());

  Future<String> createCourse({
    required String name,
    required String code,
    required String description,
    required String gradeLevel,
  }) async {
    _validate(name, code, gradeLevel);
    final now = DateTime.now();
    final ref = _courses.doc();
    await ref.set(CourseModel(id: ref.id, name: name, code: code,
        description: description, gradeLevel: gradeLevel,
        createdAt: now, updatedAt: now).toMap());
    return ref.id;
  }

  Future<void> updateCourse(CourseModel course) async {
    _validate(course.name, course.code, course.gradeLevel);
    final data = course.toMap()..remove('createdAt');
    await _courses.doc(course.id).update({...data, 'updatedAt': Timestamp.now()});
  }

  Future<void> setCourseActive(String id, bool active) =>
      _courses.doc(id).update({'active': active, 'updatedAt': Timestamp.now()});

  Future<void> enrollStudent({
    required String studentId, required String courseId,
    required String className, required String section,
  }) async {
    if ([studentId, courseId, className, section].any((value) => value.trim().isEmpty)) {
      throw ArgumentError('Student, course, class and section are required.');
    }
    await _enrollments.doc('${studentId}_${courseId}').set({
      'studentId': studentId, 'courseId': courseId,
      'class': className.trim(), 'section': section.trim(),
      'active': true, 'createdAt': Timestamp.now(),
    }, SetOptions(merge: true));
  }

  Future<void> removeEnrollment(String studentId, String courseId) =>
      _enrollments.doc('${studentId}_${courseId}').update({'active': false});

  Stream<List<Map<String, dynamic>>> watchStudentEnrollments(String studentId) =>
      _enrollments.where('studentId', isEqualTo: studentId)
          .where('active', isEqualTo: true).snapshots().asyncMap((snapshot) async {
        final list = <Map<String, dynamic>>[];
        for (final enrollment in snapshot.docs) {
          final courseId = enrollment.data()['courseId'] as String;
          final course = await _courses.doc(courseId).get();
          if (course.exists) list.add({...enrollment.data(), 'course': course.data(), 'courseId': course.id});
        }
        return list;
      });

  /// Stores assignments under the canonical ID used by Firestore Rules:
  /// courseId_class_section. Legacy teacher-prefixed IDs are not compatible.
  Future<void> assignTeacher({
    required String teacherId, required String courseId,
    required String className, required String section,
  }) async {
    if ([teacherId, courseId, className, section].any((value) => value.trim().isEmpty)) {
      throw ArgumentError('Teacher, course, class and section are required.');
    }
    final normalizedClass = className.trim();
    final normalizedSection = section.trim();
    final assignmentId = '${courseId}_${normalizedClass}_${normalizedSection}';
    await _assignments.doc(assignmentId).set({
      'teacherId': teacherId.trim(), 'courseId': courseId.trim(),
      'class': normalizedClass, 'section': normalizedSection,
      'active': true, 'createdAt': Timestamp.now(),
    }, SetOptions(merge: true));
  }

  void _validate(String name, String code, String gradeLevel) {
    if (name.trim().isEmpty || code.trim().isEmpty || gradeLevel.trim().isEmpty) {
      throw ArgumentError('Course name, code and grade level are required.');
    }
    if (name.length > 120 || code.length > 30 || gradeLevel.length > 50) {
      throw ArgumentError('Course fields exceed permitted length.');
    }
  }
}
