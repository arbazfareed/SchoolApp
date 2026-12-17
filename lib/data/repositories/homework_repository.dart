import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/homework_assignment.dart';
import '../models/homework_submission.dart';

/// Firestore access for teacher-authored homework assignments.
///
/// Firestore Rules independently verify the teacher's active class assignment;
/// client-side checks here are for fast, understandable validation only.
class HomeworkRepository {
  HomeworkRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _assignments =>
      _db.collection('homework_assignments');

  Future<String> create({
    required String teacherId,
    required String courseId,
    required String className,
    required String section,
    required String title,
    required String instructions,
    DateTime? dueAt,
    bool isPublished = true,
  }) async {
    final now = DateTime.now();
    final ref = _assignments.doc();
    final assignment = HomeworkAssignment(
      id: ref.id,
      teacherId: teacherId.trim(),
      courseId: courseId.trim(),
      className: className.trim(),
      section: section.trim(),
      title: title.trim(),
      instructions: instructions.trim(),
      dueAt: dueAt,
      isPublished: isPublished,
      createdAt: now,
      updatedAt: now,
    );
    if (!assignment.isValid) {
      throw ArgumentError('Teacher, class, title and instructions are required; title and instructions must fit their limits.');
    }
    await ref.set(assignment.toFirestore());
    return ref.id;
  }

  /// Teacher-scoped stream. Rules require the signed-in active teacher to own
  /// each assignment; sorting is in memory to avoid an extra composite index.
  Stream<List<HomeworkAssignment>> watchTeacherAssignments(String teacherId) {
    final normalizedId = teacherId.trim();
    if (normalizedId.isEmpty) {
      throw ArgumentError('Teacher ID is required.');
    }
    return _assignments
        .where('teacherId', isEqualTo: normalizedId)
        .snapshots()
        .map((snapshot) {
          final assignments = snapshot.docs
              .map((doc) => HomeworkAssignment.tryFromFirestore(
                    id: doc.id,
                    data: doc.data(),
                  ))
              .whereType<HomeworkAssignment>()
              .toList();
          assignments.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return assignments;
        });
  }

  /// Streams responses for one teacher-owned homework item.
  /// Firestore Rules verify ownership through the referenced homework document
  /// and the teacher's active course assignment.
  Stream<List<HomeworkSubmission>> watchTeacherSubmissions({
    required String teacherId,
    required String homeworkId,
  }) {
    if (teacherId.trim().isEmpty || homeworkId.trim().isEmpty) {
      throw ArgumentError('Teacher and homework IDs are required.');
    }
    return _db
        .collection('homework_submissions')
        .where('homeworkId', isEqualTo: homeworkId.trim())
        .snapshots()
        .map((snapshot) {
          final submissions = snapshot.docs
              .map((doc) => HomeworkSubmission.tryFromFirestore(
                    id: doc.id,
                    data: doc.data(),
                  ))
              .whereType<HomeworkSubmission>()
              .toList();
          submissions.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
          return submissions;
        });
  }

  /// Streams only published homework for the class and section linked to
  /// the signed-in student's Auth UID. Firestore Rules independently enforce
  /// the same placement and publication constraints.
  Stream<List<HomeworkAssignment>> watchPublishedForStudent(String authUid) async* {
    final normalizedUid = authUid.trim();
    if (normalizedUid.isEmpty) {
      throw ArgumentError('Student account ID is required.');
    }
    final link = await _db.collection('student_auth_links').doc(normalizedUid).get();
    final studentId = link.data()?['studentId'];
    if (!link.exists || studentId is! String || studentId.trim().isEmpty) {
      throw StateError('Your school student record is not linked to this login.');
    }
    final student = await _db.collection('students').doc(studentId).get();
    final data = student.data();
    final className = data?['class'];
    final section = data?['section'];
    if (!student.exists || className is! String || className.trim().isEmpty ||
        section is! String || section.trim().isEmpty) {
      throw StateError('Your class and section could not be found. Contact the school administrator.');
    }
    yield* _assignments
        .where('class', isEqualTo: className)
        .where('section', isEqualTo: section)
        .where('isPublished', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
          final assignments = snapshot.docs
              .map((doc) => HomeworkAssignment.tryFromFirestore(
                    id: doc.id,
                    data: doc.data(),
                  ))
              .whereType<HomeworkAssignment>()
              .where((assignment) => assignment.isPublished)
              .toList();
          assignments.sort((a, b) {
            final aDue = a.dueAt ?? DateTime(9999);
            final bDue = b.dueAt ?? DateTime(9999);
            final dueOrder = aDue.compareTo(bDue);
            return dueOrder != 0 ? dueOrder : b.createdAt.compareTo(a.createdAt);
          });
          return assignments;
        });
  }

  Future<String> _linkedStudentId(String authUid) async {
    final uid = authUid.trim();
    if (uid.isEmpty) throw ArgumentError('Student account ID is required.');
    final link = await _db.collection('student_auth_links').doc(uid).get();
    final studentId = link.data()?['studentId'];
    if (!link.exists || studentId is! String || studentId.trim().isEmpty) {
      throw StateError('Your school student record is not linked to this login.');
    }
    return studentId.trim();
  }

  /// Streams only this student's saved responses for the linked class and section.
  /// The equality filters let Firestore Rules prove the student-owned scope,
  /// while one listener avoids a separate read for every homework card.
  Stream<List<HomeworkSubmission>> watchStudentSubmissions(String authUid) async* {
    final normalizedUid = authUid.trim();
    if (normalizedUid.isEmpty) {
      throw ArgumentError('Student account ID is required.');
    }
    final studentId = await _linkedStudentId(normalizedUid);
    final studentSnapshot = await _db.collection('students').doc(studentId).get();
    final studentData = studentSnapshot.data();
    final className = studentData?['class'];
    final section = studentData?['section'];
    if (!studentSnapshot.exists ||
        className is! String || className.trim().isEmpty ||
        section is! String || section.trim().isEmpty) {
      throw StateError('Your class and section could not be found.');
    }
    yield* _db.collection('homework_submissions')
        .where('studentId', isEqualTo: studentId)
        .where('authUid', isEqualTo: normalizedUid)
        .where('class', isEqualTo: className)
        .where('section', isEqualTo: section)
        .snapshots()
        .map((snapshot) {
          final submissions = snapshot.docs
              .map((doc) => HomeworkSubmission.tryFromFirestore(
                    id: doc.id,
                    data: doc.data(),
                  ))
              .whereType<HomeworkSubmission>()
              .toList();
          submissions.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          return submissions;
        });
  }

  /// Reads only this student's response for the selected homework.
  Future<HomeworkSubmission?> getStudentSubmission({
    required String authUid,
    required String homeworkId,
  }) async {
    final studentId = await _linkedStudentId(authUid);
    final studentSnapshot = await _db.collection('students').doc(studentId).get();
    final studentData = studentSnapshot.data();
    final className = studentData?['class'];
    final section = studentData?['section'];
    if (!studentSnapshot.exists ||
        className is! String || className.trim().isEmpty ||
        section is! String || section.trim().isEmpty) {
      throw StateError('Your class and section could not be found.');
    }
    final snapshots = await _db
        .collection('homework_submissions')
        .where('studentId', isEqualTo: studentId)
        .where('authUid', isEqualTo: authUid.trim())
        .where('homeworkId', isEqualTo: homeworkId)
        .where('class', isEqualTo: className)
        .where('section', isEqualTo: section)
        .limit(1)
        .get();
    if (snapshots.docs.isEmpty) return null;
    final snapshot = snapshots.docs.first;
    return HomeworkSubmission.tryFromFirestore(
      id: snapshot.id,
      data: snapshot.data(),
    );
  }

  /// Saves a text response under a deterministic per-student/per-homework ID.
  /// Firestore Rules independently verify the linked identity and class scope.
  Future<void> submitStudentResponse({
    required String authUid,
    required String homeworkId,
    required String response,
  }) async {
    final normalizedResponse = response.trim();
    if (normalizedResponse.isEmpty || normalizedResponse.length > 5000) {
      throw ArgumentError('Enter a response of 1 to 5,000 characters.');
    }
    final studentId = await _linkedStudentId(authUid);
    final homeworkSnapshot = await _assignments.doc(homeworkId).get();
    final homework = homeworkSnapshot.exists
        ? HomeworkAssignment.tryFromFirestore(
            id: homeworkSnapshot.id,
            data: homeworkSnapshot.data()!,
          )
        : null;
    if (homework == null || !homework.isPublished) {
      throw StateError('This homework is no longer available for submission.');
    }
    final studentSnapshot = await _db.collection('students').doc(studentId).get();
    final studentData = studentSnapshot.data();
    if (!studentSnapshot.exists ||
        studentData?['class'] != homework.className ||
        studentData?['section'] != homework.section) {
      throw StateError('This homework is not assigned to your linked class and section.');
    }

    final now = DateTime.now();
    final submissionId = '${homeworkId}_${studentId}';
    final ref = _db.collection('homework_submissions').doc(submissionId);
    final existing = await getStudentSubmission(
      authUid: authUid,
      homeworkId: homeworkId,
    );
    final submission = HomeworkSubmission(
      id: submissionId,
      homeworkId: homeworkId,
      studentId: studentId,
      authUid: authUid.trim(),
      className: homework.className,
      section: homework.section,
      courseId: homework.courseId,
      response: normalizedResponse,
      submittedAt: existing?.submittedAt ?? now,
      updatedAt: now,
    );
    if (!submission.isValid) throw ArgumentError('The homework response is invalid.');
    await ref.set(submission.toFirestore());
  }

  Future<void> update(HomeworkAssignment assignment) async {
    if (!assignment.isValid) {
      throw ArgumentError('Homework assignment is invalid.');
    }
    final updated = HomeworkAssignment(
      id: assignment.id,
      teacherId: assignment.teacherId.trim(),
      courseId: assignment.courseId.trim(),
      className: assignment.className.trim(),
      section: assignment.section.trim(),
      title: assignment.title.trim(),
      instructions: assignment.instructions.trim(),
      dueAt: assignment.dueAt,
      isPublished: assignment.isPublished,
      createdAt: assignment.createdAt,
      updatedAt: DateTime.now(),
    );
    await _assignments.doc(assignment.id).update(updated.toFirestore());
  }
}
