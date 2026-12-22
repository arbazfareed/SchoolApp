import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:school_system/data/models/student_data_model.dart';

/// Student data access with validation, duplicate checks and cache invalidation.
class StudentRepository {
  static final StudentRepository _instance = StudentRepository._internal();
  factory StudentRepository() => _instance;
  StudentRepository._internal();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<StudentDataModel>? _cachedStudents;
  DateTime? _lastCacheUpdate;
  static const Duration _cacheExpiration = Duration(minutes: 10);
  static const int defaultPageSize = 50;

  /// Fetch a bounded page plus one sentinel record to detect another page.
  Future<StudentPage> getStudentsPage({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int pageSize = defaultPageSize,
    String? studentClass,
    String? studentSection,
  }) async {
    if (pageSize < 1 || pageSize > 100) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be between 1 and 100.');
    }
    if (startAfter == null) _clearCache();
    Query<Map<String, dynamic>> query = _firestore.collection('students');
    final normalizedClass = studentClass?.trim();
    if (normalizedClass != null && normalizedClass.isNotEmpty) {
      query = query.where('class', isEqualTo: normalizedClass);
    }
    final normalizedSection = studentSection?.trim();
    if (normalizedSection != null && normalizedSection.isNotEmpty) {
      if (normalizedClass == null || normalizedClass.isEmpty) {
        throw ArgumentError('A class must be selected before filtering by section.');
      }
      query = query.where('section', isEqualTo: normalizedSection);
    }
    // Document-ID ordering includes legacy records that predate createdAt.
    query = query.orderBy(FieldPath.documentId).limit(pageSize + 1);
    if (startAfter != null) query = query.startAfterDocument(startAfter);
    final snapshot = await query.get();
    final hasMore = snapshot.docs.length > pageSize;
    final pageDocs = snapshot.docs.take(pageSize).toList(growable: false);
    final students = pageDocs.map(StudentDataModel.fromFirestore).toList(growable: false);
    if (startAfter == null && !hasMore && normalizedClass == null) {
      _cacheStudents(students);
    }
    return StudentPage(
      students: students,
      lastDocument: pageDocs.isEmpty ? startAfter : pageDocs.last,
      hasMore: hasMore,
    );
  }

  String _validate(StudentDataModel s) {
    if (s.fullName.trim().isEmpty) return 'Student name is required.';
    if (s.rollNumber.trim().isEmpty) return 'Roll number is required.';
    if (s.studentClass.trim().isEmpty) return 'Class is required.';
    if (s.section.trim().isEmpty) return 'Section is required.';
    if (s.attendancePercent < 0 || s.attendancePercent > 100) return 'Attendance must be between 0 and 100.';
    return '';
  }

  Future<List<StudentDataModel>> getAllStudents({bool forceRefresh = false}) async {
    if (!forceRefresh && _isCacheValid() && _cachedStudents != null) return _cachedStudents!;
    try {
      final snap = await _firestore.collection('students').orderBy(FieldPath.documentId).get();
      final list = snap.docs.map((d) => StudentDataModel.fromFirestore(d)).toList();
      _cacheStudents(list); return list;
    } catch (_) { if (_cachedStudents != null) return _cachedStudents!; rethrow; }
  }

  /// Loads a bounded set of student profiles by their stable Firestore IDs.
  /// Chunking avoids N+1 reads and also resolves students who have since moved
  /// to another class or section. Missing/deleted profiles are omitted so the
  /// attendance report can retain its ID fallback.
  Future<Map<String, StudentDataModel>> getStudentsByIds(
    Iterable<String> studentIds,
  ) async {
    final ids = studentIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (ids.isEmpty) return const <String, StudentDataModel>{};

    const chunkSize = 30;
    final result = <String, StudentDataModel>{};
    for (var start = 0; start < ids.length; start += chunkSize) {
      final end = start + chunkSize < ids.length ? start + chunkSize : ids.length;
      final snapshot = await _firestore
          .collection('students')
          .where(FieldPath.documentId, whereIn: ids.sublist(start, end))
          .get();
      for (final document in snapshot.docs) {
        result[document.id] = StudentDataModel.fromFirestore(document);
      }
    }
    return result;
  }

  Future<StudentDataModel?> getStudentById(String id) async {
    if (id.trim().isEmpty) throw ArgumentError('Student ID is required.');
    final doc = await _firestore.collection('students').doc(id).get();
    return doc.exists ? StudentDataModel.fromFirestore(doc) : null;
  }

  /// Returns up to 100 student login accounts that are not linked to another
  /// school record. Administrators explicitly select the intended account.
  Future<List<Map<String, String>>> getAvailableStudentAuthAccounts(
      {required String schoolStudentId}) async {
    final accounts = await _firestore
        .collection('users')
        .where('role', isEqualTo: 'student')
        .limit(100)
        .get();
    final candidates = await Future.wait(accounts.docs.map((account) async {
      final mapping = await _firestore
          .collection('student_auth_links')
          .doc(account.id)
          .get();
      if (mapping.exists && mapping.data()?['studentId'] != schoolStudentId) {
        return null;
      }
      return <String, String>{
        'uid': account.id,
        'fullName': (account.data()['fullName'] ?? '').toString(),
        'email': (account.data()['email'] ?? '').toString(),
      };
    }));
    return candidates.whereType<Map<String, String>>().toList(growable: false);
  }

  /// Creates an admin-controlled mapping from Firebase Auth UID to the
  /// school's existing student document ID without changing attendance IDs.
  Future<void> linkStudentAuthAccount({
    required String schoolStudentId,
    required String authUid,
  }) async {
    if (schoolStudentId.trim().isEmpty || authUid.trim().isEmpty) {
      throw ArgumentError('Both student record and login account are required.');
    }
    final adminUid = FirebaseAuth.instance.currentUser?.uid;
    if (adminUid == null) throw StateError('Please sign in again as an administrator.');

    final studentRef = _firestore.collection('students').doc(schoolStudentId);
    final userRef = _firestore.collection('users').doc(authUid);
    final mappingRef = _firestore.collection('student_auth_links').doc(authUid);
    final student = await studentRef.get();
    if (!student.exists) throw StateError('School student record was not found.');
    final account = await userRef.get();
    if (!account.exists || account.data()?['role'] != 'student') {
      throw StateError('Selected login is not an existing student account.');
    }
    final existing = await mappingRef.get();
    if (existing.exists && existing.data()?['studentId'] != schoolStudentId) {
      throw StateError('This login account is already linked to another student.');
    }
    final duplicate = await _firestore
        .collection('student_auth_links')
        .where('studentId', isEqualTo: schoolStudentId)
        .limit(2)
        .get();
    if (duplicate.docs.any((doc) => doc.id != authUid)) {
      throw StateError('This school student record is already linked to another login.');
    }
    await mappingRef.set({
      'studentId': schoolStudentId,
      'linkedAt': FieldValue.serverTimestamp(),
      'linkedBy': adminUid,
    });
  }

  Future<StudentResult> addStudent(StudentDataModel student) async {
    final error = _validate(student); if (error.isNotEmpty) return StudentResult.error(error);
    try {
      if (await _isRollNumberExists(student.rollNumber.trim(), student.studentClass.trim(), student.section.trim()))
        return StudentResult.error('Roll number already exists in this class and section.');
      final ref = _firestore.collection('students').doc();
      await ref.set(student.toFirestore());
      final saved = StudentDataModel(uid: ref.id, fullName: student.fullName, email: student.email, rollNumber: student.rollNumber, studentClass: student.studentClass, section: student.section, attendancePercent: student.attendancePercent, additionalData: student.additionalData, createdAt: student.createdAt, lastUpdated: student.lastUpdated);
      _clearCache(); return StudentResult.success(saved, 'Student added successfully.');
    } catch (e) { return StudentResult.error(_friendlyError(e)); }
  }

  Future<StudentResult> updateStudent(String id, StudentDataModel student) async {
    if (id.trim().isEmpty) return StudentResult.error('Student ID is required.');
    final error = _validate(student); if (error.isNotEmpty) return StudentResult.error(error);
    try {
      final ref = _firestore.collection('students').doc(id);
      final doc = await ref.get(); if (!doc.exists) return StudentResult.error('Student not found.');
      final old = StudentDataModel.fromFirestore(doc);
      if (old.rollNumber.trim().toLowerCase() != student.rollNumber.trim().toLowerCase() ||
          old.studentClass.trim().toLowerCase() != student.studentClass.trim().toLowerCase() ||
          old.section.trim().toLowerCase() != student.section.trim().toLowerCase()) {
        if (await _isRollNumberExists(student.rollNumber.trim(), student.studentClass.trim(), student.section.trim(), excludeId: id))
          return StudentResult.error('Roll number already exists in this class and section.');
      }
      final updated = student.copyWith(lastUpdated: DateTime.now());
      final data = updated.toFirestore();
      data['createdAt'] = doc.data()!['createdAt'];

      // Keep active course relationships consistent with the student's new
      // placement. A grade/class transfer deactivates old-grade enrollments;
      // administrators can then enroll the student in the new grade's courses.
      // A section-only transfer moves active enrollments with the student.
      final enrollmentSnapshot = await _firestore
          .collection('enrollments')
          .where('studentId', isEqualTo: id)
          .get();
      final activeEnrollments = enrollmentSnapshot.docs
          .where((enrollment) => enrollment.data()['active'] == true)
          .toList(growable: false);
      if (activeEnrollments.length > 499) {
        return StudentResult.error(
          'This student has too many active course enrollments to transfer safely. Deactivate or review enrollments first.',
        );
      }

      final classChanged = old.studentClass.trim() != student.studentClass.trim();
      final sectionChanged = old.section.trim() != student.section.trim();
      final batch = _firestore.batch();
      batch.update(ref, data);
      for (final enrollment in activeEnrollments) {
        if (classChanged) {
          // Retain the old class/section on the inactive record as history.
          // Refresh required identity fields for legacy enrollment documents.
          batch.update(enrollment.reference, {
            'active': false,
            'studentName': student.fullName.trim(),
            'rollNumber': student.rollNumber.trim(),
          });
        } else if (sectionChanged) {
          batch.update(enrollment.reference, {
            'class': student.studentClass.trim(),
            'section': student.section.trim(),
            'studentName': student.fullName.trim(),
            'rollNumber': student.rollNumber.trim(),
          });
        }
      }
      await batch.commit();
      _clearCache();
      final message = classChanged
          ? 'Student updated. Previous class enrollments were deactivated; enroll the student in courses for the new class.'
          : sectionChanged
              ? 'Student updated. Active course enrollments were moved to the new section.'
              : 'Student updated successfully.';
      return StudentResult.success(updated, message);
    } catch (e) { return StudentResult.error(_friendlyError(e)); }
  }

  Future<StudentResult> deleteStudent(String id) async {
    final studentId = id.trim();
    if (studentId.isEmpty) {
      return StudentResult.error('Student ID is required.');
    }
    try {
      final studentRef = _firestore.collection('students').doc(studentId);
      final student = await studentRef.get();
      if (!student.exists) {
        return StudentResult.error('Student not found.');
      }

      // Remove legacy duplicate mappings and deactivate every active course
      // enrollment before deleting the profile. Keep inactive enrollment
      // documents, attendance and marks as historical records.
      final links = await _firestore
          .collection('student_auth_links')
          .where('studentId', isEqualTo: studentId)
          .get();
      final enrollments = await _firestore
          .collection('enrollments')
          .where('studentId', isEqualTo: studentId)
          .get();
      final activeEnrollments = enrollments.docs
          .where((enrollment) => enrollment.data()['active'] == true)
          .toList(growable: false);

      // One Firestore batch is limited to 500 writes. Count all operations,
      // including the profile deletion, before making any changes.
      final writeCount = links.docs.length + activeEnrollments.length + 1;
      if (writeCount > 500) {
        return StudentResult.error(
          'This student has too many linked records to delete safely in one operation. Review duplicate login links or active enrollments first.',
        );
      }

      final batch = _firestore.batch();
      for (final link in links.docs) {
        batch.delete(link.reference);
      }
      for (final enrollment in activeEnrollments) {
        batch.update(enrollment.reference, {'active': false});
      }
      batch.delete(studentRef);
      await batch.commit();

      // Enrollment history, attendance and marks are intentionally retained.
      _clearCache();
      return StudentResult.success(
        null,
        'Student profile deleted. Linked login access was disconnected, active course enrollments were closed, and historical enrollment, attendance and marks were retained.',
      );
    } catch (e) {
      return StudentResult.error(_friendlyError(e));
    }
  }

  Future<List<StudentDataModel>> getStudentsByClassAndSection(String className, String section) async {
    if (className.trim().isEmpty || section.trim().isEmpty) throw ArgumentError('Class and section are required.');
    final snap = await _firestore.collection('students').where('class', isEqualTo: className.trim())
        .where('section', isEqualTo: section.trim()).orderBy('rollNumber').get();
    return snap.docs.map((d) => StudentDataModel.fromFirestore(d)).toList();
  }

  Future<bool> _isRollNumberExists(String roll, String className, String section, {String? excludeId}) async {
    final snap = await _firestore.collection('students').where('rollNumber', isEqualTo: roll)
        .where('class', isEqualTo: className).where('section', isEqualTo: section).get();
    return snap.docs.any((d) => d.id != excludeId);
  }

  String _friendlyError(Object e) {
    if (e is FirebaseException) {
      switch (e.code) {
        case 'permission-denied': return 'Permission denied. Please check your account access.';
        case 'unavailable': return 'Firebase is temporarily unavailable. Please try again.';
        case 'deadline-exceeded': return 'The request timed out. Please try again.';
        case 'network-request-failed': return 'Network connection failed. Please check your internet.';
        default: return 'Student operation failed. Please try again.';
      }
    }
    return 'Student operation failed. Please check the information and try again.';
  }

  void _cacheStudents(List<StudentDataModel> list) { _cachedStudents = list; _lastCacheUpdate = DateTime.now(); }
  bool _isCacheValid() => _lastCacheUpdate != null && DateTime.now().difference(_lastCacheUpdate!) < _cacheExpiration;
  void _clearCache() { _cachedStudents = null; _lastCacheUpdate = null; }

  Stream<List<StudentDataModel>> getStudentsStream() {
    return _firestore.collection('students').orderBy(FieldPath.documentId).snapshots().map((snap) {
      final list = snap.docs.map((d) => StudentDataModel.fromFirestore(d)).toList();
      _cacheStudents(list); return list;
    });
  }
}

class StudentPage {
  final List<StudentDataModel> students;
  final DocumentSnapshot<Map<String, dynamic>>? lastDocument;
  final bool hasMore;

  const StudentPage({
    required this.students,
    required this.lastDocument,
    required this.hasMore,
  });
}

class StudentResult {
  final bool isSuccess; final StudentDataModel? student; final String message;
  StudentResult._(this.isSuccess, this.student, this.message);
  factory StudentResult.success(StudentDataModel? s, String m) => StudentResult._(true, s, m);
  factory StudentResult.error(String m) => StudentResult._(false, null, m);
}
