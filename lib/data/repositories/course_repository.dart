import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/course_model.dart';
import '../policies/course_deactivation_policy.dart';

class CourseRepository {
  CourseRepository({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _courses => _db.collection('courses');
  CollectionReference<Map<String, dynamic>> get _enrollments => _db.collection('enrollments');
  CollectionReference<Map<String, dynamic>> get _assignments => _db.collection('course_assignments');

  /// Allocates a Firestore-compatible ID locally before the first save.
  /// No document is created until createCourse is called.
  String generateCourseId() => _courses.doc().id;

  Stream<List<CourseModel>> watchCourses({bool activeOnly = false}) =>
      _courses.orderBy('name').snapshots().map((s) => s.docs
          .map((d) => CourseModel.fromMap(d.id, d.data()))
          .where((c) => !activeOnly || c.active)
          .toList());

  Future<String> createCourse({
    String? id,
    required String name,
    required String code,
    required String description,
    required String gradeLevel,
  }) async {
    _validate(name, code, gradeLevel);
    final courseId = id ?? generateCourseId();
    if (courseId.trim().isEmpty || courseId.trim().length > 128 || courseId.contains('/')) {
      throw ArgumentError('A valid generated course ID is required.');
    }
    final now = DateTime.now();
    final ref = _courses.doc(courseId);
    await _db.runTransaction((tx) async {
      final existing = await tx.get(ref);
      if (existing.exists) throw StateError('Course ID already exists. Generate a new course ID.');
      tx.set(ref, CourseModel(
        id: courseId,
        name: name,
        code: code,
        description: description,
        gradeLevel: gradeLevel,
        createdAt: now,
        updatedAt: now,
      ).toMap());
    });
    return ref.id;
  }

  Future<void> updateCourse(CourseModel c) async {
    _validate(c.name, c.code, c.gradeLevel);
    final data = c.toMap()..remove('createdAt');
    await _courses.doc(c.id).update({...data, 'updatedAt': Timestamp.now()});
  }

  Future<void> setCourseActive(String id, bool active) async {
    final courseRef = _courses.doc(id);

    // cloud_firestore 5.x transactions can read document references, not
    // collection queries. Read the dependent records before opening the
    // transaction, then update the course document transactionally.
    if (!active) {
      final assignments = await _assignments
          .where('courseId', isEqualTo: id)
          .where('active', isEqualTo: true)
          .get();
      final enrollments = await _enrollments
          .where('courseId', isEqualTo: id)
          .where('active', isEqualTo: true)
          .get();
      final blockedReason = CourseDeactivationPolicy.blockedReason(
        activeAssignmentCount: assignments.docs.length,
        activeEnrollmentCount: enrollments.docs.length,
      );
      if (blockedReason != null) throw StateError(blockedReason);
    }

    await _db.runTransaction((tx) async {
      final course = await tx.get(courseRef);
      if (!course.exists) {
        throw StateError('Course not found.');
      }
      tx.update(courseRef, {
        'active': active,
        'updatedAt': Timestamp.now(),
      });
    });
  }

  /// Enroll only when the student, course, class, section and assigned
  /// teacher are all current and active. Firestore Rules enforce the same
  /// relationship for every client, including writes outside this repository.
  Future<void> enrollStudent({required String studentId, required String courseId, required String className, required String section}) async {
    if ([studentId, courseId, className, section].any((v) => v.trim().isEmpty)) {
      throw ArgumentError('Student, course, class and section are required.');
    }
    final studentRef = _db.collection('students').doc(studentId);
    final courseRef = _courses.doc(courseId);
    final classRef = _db.collection('school_classes').doc(className.trim());
    final assignmentRef = _assignments.doc('${courseId}_${className.trim()}_${section.trim()}');
    final enrollmentRef = _enrollments.doc('${studentId}_${courseId}');
    await _db.runTransaction((tx) async {
      final student = await tx.get(studentRef);
      final course = await tx.get(courseRef);
      final schoolClass = await tx.get(classRef);
      final assignment = await tx.get(assignmentRef);
      final existing = await tx.get(enrollmentRef);
      if (!student.exists) throw StateError('Student not found.');
      final studentData = student.data()!;
      final actualClass = (studentData['class'] ?? '').toString().trim();
      final actualSection = (studentData['section'] ?? '').toString().trim();
      if (actualClass != className.trim() || actualSection != section.trim()) {
        throw StateError('Student class or section changed. Refresh and try again.');
      }
      if (!course.exists || course.data()?['active'] != true ||
          (course.data()?['gradeLevel'] ?? '').toString().trim() != actualClass) {
        throw StateError('Course is inactive or does not match the student class.');
      }
      final sections = schoolClass.data()?['sections'];
      if (!schoolClass.exists || schoolClass.data()?['active'] != true ||
          sections is! List || !sections.contains(actualSection)) {
        throw StateError('Student class or section is not active in the class registry.');
      }
      if (!assignment.exists || assignment.data()?['active'] != true ||
          assignment.data()?['courseId'] != courseId ||
          assignment.data()?['class'] != actualClass ||
          assignment.data()?['section'] != actualSection) {
        throw StateError('An active teacher assignment is required before enrollment.');
      }
      final teacherId = (assignment.data()?['teacherId'] ?? '').toString();
      if (teacherId.isEmpty) throw StateError('The assigned teacher account is missing or disabled.');
      final teacher = await tx.get(_db.collection('users').doc(teacherId));
      if (!teacher.exists || teacher.data()?['role'] != 'teacher' || teacher.data()?['accountDisabled'] == true) {
        throw StateError('The assigned teacher account is missing or disabled.');
      }
      if (existing.exists && existing.data()?['active'] == true) {
        throw StateError('Student is already enrolled in this course.');
      }
      tx.set(enrollmentRef, {
        'studentId': studentId,
        'courseId': courseId,
        'class': actualClass,
        'section': actualSection,
        'studentName': (studentData['fullName'] ?? '').toString().trim(),
        'rollNumber': (studentData['rollNumber'] ?? '').toString().trim(),
        'active': true,
        'createdAt': existing.exists ? (existing.data()?['createdAt'] ?? Timestamp.now()) : Timestamp.now(),
      });
    });
  }

  Future<void> removeEnrollment(String studentId, String courseId) =>
      _enrollments.doc('${studentId}_${courseId}').update({'active': false});

  Stream<List<Map<String, dynamic>>> watchTeacherAssignments(String teacherId) =>
      _assignments.where('teacherId', isEqualTo: teacherId).where('active', isEqualTo: true).snapshots()
          .map((s) => s.docs.map((d) => {...d.data(), 'id': d.id}).toList());

  Stream<List<Map<String, dynamic>>> watchAssignedRoster({required String courseId, required String className, required String section}) =>
      _enrollments.where('courseId', isEqualTo: courseId).where('class', isEqualTo: className).where('section', isEqualTo: section).where('active', isEqualTo: true).snapshots()
          .map((s) => s.docs.map((d) => {...d.data(), 'id': d.id}).toList());

  Stream<List<Map<String, dynamic>>> watchStudentEnrollments(String studentId) =>
      _enrollments.where('studentId', isEqualTo: studentId).where('active', isEqualTo: true).snapshots().asyncMap((s) async {
        final list = <Map<String, dynamic>>[];
        for (final e in s.docs) {
          final enrollment = e.data();
          final courseId = enrollment['courseId'] as String;
          final className = (enrollment['class'] ?? '').toString();
          final section = (enrollment['section'] ?? '').toString();
          if (className.isEmpty || section.isEmpty) continue;

          final course = await _courses.doc(courseId).get();
          if (!course.exists || course.data()?['active'] != true ||
              course.data()?['gradeLevel'] != className) {
            continue;
          }

          final assignment = await _assignments
              .doc('${courseId}_${className}_${section}').get();
          if (!assignment.exists || assignment.data()?['active'] != true ||
              assignment.data()?['courseId'] != courseId ||
              assignment.data()?['class'] != className ||
              assignment.data()?['section'] != section) {
            continue;
          }

          final teacherId = (assignment.data()?['teacherId'] ?? '').toString();
          if (teacherId.isEmpty) continue;
          final teacher = await _db.collection('users').doc(teacherId).get();
          if (!teacher.exists || teacher.data()?['role'] != 'teacher' ||
              teacher.data()?['accountDisabled'] == true) {
            continue;
          }

          final schoolClass = await _db.collection('school_classes')
              .doc(className).get();
          final sections = schoolClass.data()?['sections'];
          if (!schoolClass.exists || schoolClass.data()?['active'] != true ||
              sections is! List || !sections.contains(section)) {
            continue;
          }

          list.add({...enrollment, 'course': course.data(), 'courseId': course.id});
        }
        return list;
      });

  /// Assignment ID matches canonical Firestore Rules ID. Validate all
  /// referenced records in one transaction before creating the assignment.
  Future<void> assignTeacher({required String teacherId, required String courseId, required String className, required String section}) async {
    if ([teacherId, courseId, className, section].any((v) => v.trim().isEmpty)) {
      throw ArgumentError('Teacher, course, class and section are required.');
    }
    final teacher = teacherId.trim();
    final cls = className.trim();
    final sec = section.trim();
    final ref = _assignments.doc('${courseId.trim()}_${cls}_${sec}');
    await _db.runTransaction((tx) async {
      final old = await tx.get(ref);
      final course = await tx.get(_courses.doc(courseId.trim()));
      final schoolClass = await tx.get(_db.collection('school_classes').doc(cls));
      final teacherProfile = await tx.get(_db.collection('users').doc(teacher));
      if (!course.exists || course.data()?['active'] != true ||
          (course.data()?['gradeLevel'] ?? '').toString().trim() != cls) {
        throw StateError('Course must be active and match the selected class.');
      }
      final sections = schoolClass.data()?['sections'];
      if (!schoolClass.exists || schoolClass.data()?['active'] != true ||
          sections is! List || !sections.contains(sec)) {
        throw StateError('Class and section must be active in the class registry.');
      }
      if (!teacherProfile.exists || teacherProfile.data()?['role'] != 'teacher' ||
          teacherProfile.data()?['accountDisabled'] == true) {
        throw StateError('Select an existing, active teacher account.');
      }
      if (old.exists && old.data()?['active'] == true && old.data()?['teacherId'] != teacher) {
        throw StateError('This course, class and section already has another active teacher.');
      }
      tx.set(ref, {
        'teacherId': teacher,
        'courseId': courseId.trim(),
        'class': cls,
        'section': sec,
        'active': true,
        'createdAt': old.exists ? (old.data()?['createdAt'] ?? Timestamp.now()) : Timestamp.now(),
      });
    });
  }

  void _validate(String name, String code, String gradeLevel) {
    if (name.trim().isEmpty || code.trim().isEmpty || gradeLevel.trim().isEmpty) {
      throw ArgumentError('Course name, code and grade level are required.');
    }
    if (name.trim().length > 120 || code.trim().length > 30 || gradeLevel.trim().length > 50) {
      throw ArgumentError('Course fields exceed permitted length.');
    }
  }
}
