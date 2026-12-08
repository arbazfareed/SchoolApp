import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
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

  /// Teacher-facing student results constrained to one assigned course/class/section.
  /// Every filter is required so Firestore Rules can prove the teacher's access.
  Stream<List<MarkRecord>> watchStudentClassMarks({
    required String studentId,
    required String courseId,
    required String className,
    required String section,
  }) {
    if ([studentId, courseId, className, section]
        .any((value) => value.trim().isEmpty)) {
      throw ArgumentError('Student, course, class and section are required.');
    }
    return _marks
        .where('studentId', isEqualTo: studentId.trim())
        .where('courseId', isEqualTo: courseId.trim())
        .where('class', isEqualTo: className.trim())
        .where('section', isEqualTo: section.trim())
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MarkRecord.tryFromData(id: doc.id, data: doc.data()))
            .whereType<MarkRecord>()
            .toList(growable: false));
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

  /// Streams assessments for the teacher's currently active class/course
  /// assignments. Marks are stored per student, so matching records are
  /// grouped into one dashboard item. Each marks query is scoped to one
  /// active assignment so Firestore Rules can enforce class-level access.
  Stream<List<Map<String, dynamic>>> watchRecentTeacherAssessments(
    String teacherId, {
    int documentLimit = 500,
    int assessmentLimit = 3,
  }) {
    final normalizedTeacherId = teacherId.trim();
    if (normalizedTeacherId.isEmpty) {
      throw ArgumentError('Teacher ID is required.');
    }
    if (documentLimit < 1 || documentLimit > 1000) {
      throw ArgumentError('Document limit must be between 1 and 1000.');
    }
    if (assessmentLimit < 1 || assessmentLimit > 100) {
      throw ArgumentError('Assessment limit must be between 1 and 100.');
    }

    final controller = StreamController<List<Map<String, dynamic>>>();
    final assignments = _db
        .collection('course_assignments')
        .where('teacherId', isEqualTo: normalizedTeacherId)
        .where('active', isEqualTo: true);
    final subscriptions =
        <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];
    final documentsByAssignment = <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? assignmentSubscription;

    void emitRecent() {
      final grouped = <String, Map<String, dynamic>>{};
      for (final documents in documentsByAssignment.values) {
        for (final document in documents) {
          final data = document.data();
          final courseId = data['courseId'];
          final className = data['class'];
          final section = data['section'];
          final assessmentId = data['assessmentId'];
          final title = data['assessmentTitle'];
          final type = data['assessmentType'];
          final createdAtValue = data['createdAt'];
          final assessmentDateValue = data['date'];
          if (courseId is! String ||
              className is! String ||
              section is! String ||
              assessmentId is! String ||
              title is! String ||
              type is! String ||
              createdAtValue is! Timestamp) {
            continue;
          }

          final key = [courseId, className, section, assessmentId].join('|');
          final existing = grouped[key];
          if (existing == null) {
            grouped[key] = {
              'courseId': courseId,
              'class': className,
              'section': section,
              'assessmentId': assessmentId,
              'title': title,
              'type': type,
              'createdAt': createdAtValue.toDate(),
              'assessmentDate': assessmentDateValue is Timestamp
                  ? assessmentDateValue.toDate()
                  : createdAtValue.toDate(),
              'studentRecordCount': 1,
            };
          } else {
            existing['studentRecordCount'] =
                (existing['studentRecordCount'] as int) + 1;
          }
        }
      }

      final recent = grouped.values.toList()
        ..sort((a, b) =>
            (b['createdAt'] as DateTime).compareTo(a['createdAt'] as DateTime));
      if (!controller.isClosed) {
        controller.add(recent.take(assessmentLimit).toList(growable: false));
      }
    }

    assignmentSubscription = assignments.snapshots().listen(
      (snapshot) async {
        await Future.wait(subscriptions.map((subscription) => subscription.cancel()));
        subscriptions.clear();
        documentsByAssignment.clear();

        if (snapshot.docs.isEmpty) {
          emitRecent();
          return;
        }

        for (final assignment in snapshot.docs) {
          final data = assignment.data();
          final courseId = data['courseId'];
          final className = data['class'];
          final section = data['section'];
          if (courseId is! String ||
              className is! String ||
              section is! String) {
            continue;
          }

          final assignmentKey = assignment.id;
          final query = _marks
              .where('courseId', isEqualTo: courseId)
              .where('class', isEqualTo: className)
              .where('section', isEqualTo: section)
              .orderBy('createdAt', descending: true)
              .limit(documentLimit);

          subscriptions.add(query.snapshots().listen(
            (marksSnapshot) {
              documentsByAssignment[assignmentKey] = marksSnapshot.docs;
              emitRecent();
            },
            onError: (Object error, StackTrace stackTrace) {
              if (!controller.isClosed) {
                controller.addError(error, stackTrace);
              }
            },
          ));
        }

        if (subscriptions.isEmpty) emitRecent();
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!controller.isClosed) {
          controller.addError(error, stackTrace);
        }
      },
    );

    controller.onCancel = () async {
      await assignmentSubscription?.cancel();
      await Future.wait(subscriptions.map((subscription) => subscription.cancel()));
    };
    return controller.stream;
  }

  /// Loads every saved assessment score for one assigned class in an
  /// inclusive calendar-date range. Equality filters are required so
  /// Firestore Rules can prove the teacher's active assignment.
  Future<List<MarkRecord>> classRange({
    required String courseId,
    required String className,
    required String section,
    required DateTime start,
    required DateTime end,
  }) async {
    if ([courseId, className, section].any((value) => value.trim().isEmpty)) {
      throw ArgumentError('Course, class and section are required.');
    }
    final startAt = DateTime(start.year, start.month, start.day);
    final endAt = DateTime(end.year, end.month, end.day, 23, 59, 59, 999);
    if (startAt.isAfter(endAt)) {
      throw ArgumentError('Start date cannot be after end date.');
    }
    final snapshot = await _marks
        .where('courseId', isEqualTo: courseId.trim())
        .where('class', isEqualTo: className.trim())
        .where('section', isEqualTo: section.trim())
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startAt))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endAt))
        .orderBy('date', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => MarkRecord.tryFromData(id: doc.id, data: doc.data()))
        .whereType<MarkRecord>()
        .toList(growable: false);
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
