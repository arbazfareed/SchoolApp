import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/mark_record.dart';
import '../models/student_marks_result.dart';
import '../models/teacher_marks_result.dart';
import '../utils/assessment_max_score_policy.dart';
import '../utils/assessment_metadata_policy.dart';
import '../utils/assessment_identity_policy.dart';
import '../utils/mark_teacher_id_policy.dart';

class MarksRepository {
  MarksRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _marks =>
      _db.collection('marks_records');

  List<MarkRecord> _parseRecords(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final records = <MarkRecord>[];
    final invalidIds = <String>[];
    for (final doc in docs) {
      final record = MarkRecord.tryFromFirestore(doc);
      if (record == null) {
        invalidIds.add(doc.id);
      } else {
        records.add(record);
      }
    }
    if (invalidIds.isNotEmpty) {
      debugPrint(
        'MarksRepository: skipped ${invalidIds.length} invalid mark '
        'record(s): ${invalidIds.join(', ')}',
      );
    }
    return records;
  }

  /// Resolves the school student document ID linked to the signed-in account.
  /// Mark records use students/{studentId} IDs, not Firebase Auth UIDs.
  Future<String?> studentIdForAuthUid(String authUid) async {
    final normalizedUid = authUid.trim();
    if (normalizedUid.isEmpty) {
      throw ArgumentError('Authenticated user ID is required.');
    }
    final link = await _db.collection('student_auth_links').doc(normalizedUid).get();
    if (!link.exists) return null;
    final value = link.data()?['studentId'];
    return value is String && value.trim().isNotEmpty ? value.trim() : null;
  }

  Stream<List<MarkRecord>> watchStudentMarks(String studentId) =>
      watchStudentMarksWithDiagnostics(studentId)
          .map((result) => result.records);

  /// Student-only query that reports how many returned documents could not
  /// be parsed, without exposing malformed document IDs to the UI.
  Stream<StudentMarksResult> watchStudentMarksWithDiagnostics(
    String studentId,
  ) {
    if (studentId.trim().isEmpty) {
      throw ArgumentError('Student ID is required.');
    }
    return _marks
        .where('studentId', isEqualTo: studentId.trim())
        .snapshots()
        .map((snapshot) => StudentMarksResult.fromDocuments(
              snapshot.docs.map((doc) => MapEntry(doc.id, doc.data())),
            ));
  }

  Stream<List<MarkRecord>> watchClassMarks({
    required String courseId,
    required String className,
    required String section,
    required String assessmentId,
  }) {
    if ([courseId, className, section, assessmentId]
        .any((value) => value.trim().isEmpty)) {
      throw ArgumentError('Course, class, section and assessment are required.');
    }
    return watchClassMarksWithDiagnostics(
      courseId: courseId,
      className: className,
      section: section,
      assessmentId: assessmentId,
    ).map((result) => result.records);
  }

  /// Class assessment query that retains valid marks and reports rejected
  /// documents as a count, without exposing document IDs to the UI.
  Stream<TeacherMarksResult> watchClassMarksWithDiagnostics({
    required String courseId,
    required String className,
    required String section,
    required String assessmentId,
  }) {
    if ([courseId, className, section, assessmentId]
        .any((value) => value.trim().isEmpty)) {
      throw ArgumentError('Course, class, section and assessment are required.');
    }
    return _marks
        .where('courseId', isEqualTo: courseId.trim())
        .where('class', isEqualTo: className.trim())
        .where('section', isEqualTo: section.trim())
        .where('assessmentId', isEqualTo: assessmentId.trim())
        .snapshots()
        .map((snapshot) => TeacherMarksResult.fromDocuments(
              snapshot.docs.map((doc) => MapEntry(doc.id, doc.data())),
            ));
  }

  Future<void> saveAssessment({
    required String teacherId,
    required String courseId,
    required String className,
    required String section,
    required String assessmentId,
    required String assessmentTitle,
    required String assessmentType,
    required DateTime date,
    required List<Map<String, dynamic>> studentScores,
    required double maxScore,
  }) async {
    if ([teacherId, courseId, className, section, assessmentId]
        .any((value) => value.trim().isEmpty)) {
      throw ArgumentError('Assessment and class details are required.');
    }
    validateAssessmentMetadata(title: assessmentTitle, type: assessmentType);
    if (studentScores.isEmpty) {
      throw ArgumentError('No scores provided.');
    }
    if (!maxScore.isFinite || maxScore <= 0) {
      throw ArgumentError('Maximum score must be positive.');
    }
    if (studentScores.length > 450) {
      throw ArgumentError('Batch limit is 450 students.');
    }

    final validated = <({String studentId, double score})>[];
    for (final entry in studentScores) {
      final rawId = entry['studentId'];
      final rawScore = entry['score'];
      if (rawId is! String || rawId.trim().isEmpty || rawScore is! num) {
        throw ArgumentError('Each score requires a valid student ID and number.');
      }
      final score = rawScore.toDouble();
      MarkRecord.validateScore(score, maxScore);
      validated.add((studentId: rawId.trim(), score: score));
    }

    final ids = validated.map((entry) => entry.studentId).toSet();
    if (ids.length != validated.length) {
      throw ArgumentError('Student IDs must be unique and valid.');
    }

    // An assessment has one shared maximum score. Check every saved
    // student record, not only the students included in this partial save,
    // so omitted score fields cannot leave mixed maximums behind.
    final existingAssessment = await _marks
        .where('courseId', isEqualTo: courseId.trim())
        .where('class', isEqualTo: className.trim())
        .where('section', isEqualTo: section.trim())
        .where('assessmentId', isEqualTo: assessmentId.trim())
        .get();
    // assessmentIdentifier preserves the legacy 80-character slug. Two
    // longer titles/types can therefore share an ID; never merge their marks.
    validateExistingAssessmentMetadata(
      title: assessmentTitle,
      type: assessmentType,
      existingRecords: existingAssessment.docs.map((doc) => doc.data()),
    );
    validateAssessmentMaxScoreConsistency(
      requestedMaxScore: maxScore,
      existingMaxScores: existingAssessment.docs
          .map((doc) => doc.data()['maxScore']),
    );

    final now = Timestamp.now();
    final refs = validated
        .map((entry) => _marks.doc(
              '${entry.studentId}_${courseId.trim()}_${assessmentId.trim()}',
            ))
        .toList(growable: false);

    // Firestore Rules make createdAt immutable on updates. Read the target
    // documents first so corrections retain their original creation time.
    // A malformed existing record is rejected explicitly rather than sending
    // a write that is guaranteed to fail the immutable-field rule.
    final existingSnapshots = await Future.wait(refs.map((ref) => ref.get()));
    final createdAtById = <String, Timestamp>{};
    final originalTeacherIdById = <String, String>{};
    for (final snapshot in existingSnapshots) {
      if (!snapshot.exists) continue;
      final createdAt = snapshot.data()?['createdAt'];
      if (createdAt is! Timestamp) {
        throw FormatException(
          'Cannot update mark "${snapshot.id}": its createdAt timestamp is missing or invalid.',
        );
      }
      createdAtById[snapshot.id] = createdAt;
      final originalTeacherId = snapshot.data()?['teacherId'];
      if (originalTeacherId is! String || originalTeacherId.trim().isEmpty) {
        throw FormatException(
          'Cannot update mark "${snapshot.id}": its original teacherId is missing or invalid.',
        );
      }
      originalTeacherIdById[snapshot.id] = originalTeacherId.trim();
    }

    final batch = _db.batch();
    for (var index = 0; index < validated.length; index++) {
      final entry = validated[index];
      final ref = refs[index];
      batch.set(ref, {
        'studentId': entry.studentId,
        'courseId': courseId.trim(),
        'class': className.trim(),
        'section': section.trim(),
        'assessmentId': assessmentId.trim(),
        'assessmentTitle': assessmentTitle.trim(),
        'assessmentType': assessmentType.trim(),
        'teacherId': markTeacherIdForWrite(
          currentTeacherId: teacherId,
          existingTeacherId: originalTeacherIdById[ref.id],
        ),
        'score': entry.score,
        'maxScore': maxScore,
        'date': Timestamp.fromDate(date),
        'createdAt': createdAtById[ref.id] ?? now,
        'updatedAt': now,
      }, SetOptions(merge: true));
    }
    await batch.commit();
  }
}
