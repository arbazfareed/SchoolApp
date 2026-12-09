import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/homework_assignment.dart';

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
