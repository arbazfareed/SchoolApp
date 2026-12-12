import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/homework_submission.dart';

void main() {
  final submittedAt = DateTime(2026, 12, 12, 9);

  test('serializes and parses a valid homework submission', () {
    final submission = HomeworkSubmission(
      id: 'homework-1_student-1',
      homeworkId: 'homework-1',
      studentId: 'student-1',
      authUid: 'auth-1',
      className: 'Grade 7',
      section: 'A',
      courseId: 'math',
      response: 'The answer is 3/4.',
      submittedAt: DateTime(2026, 12, 12, 9),
      updatedAt: DateTime(2026, 12, 12, 9),
    );

    final parsed = HomeworkSubmission.tryFromFirestore(
      id: submission.id,
      data: submission.toFirestore(),
    );

    expect(parsed, isNotNull);
    expect(parsed!.response, 'The answer is 3/4.');
    expect(parsed.submittedAt, submittedAt);
    expect(parsed.isValid, isTrue);
  });

  test('rejects malformed and oversized submission documents', () {
    final data = {
      'homeworkId': 'homework-1',
      'studentId': 'student-1',
      'authUid': 'auth-1',
      'class': 'Grade 7',
      'section': 'A',
      'courseId': 'math',
      'response': List.filled(5001, 'x').join(),
      'submittedAt': Timestamp.fromDate(submittedAt),
      'updatedAt': Timestamp.fromDate(submittedAt),
    };

    expect(
      HomeworkSubmission.tryFromFirestore(
        id: 'homework-1_student-1',
        data: data,
      ),
      isNull,
    );
    expect(
      HomeworkSubmission.tryFromFirestore(
        id: 'homework-1_student-1',
        data: {...data, 'response': 'Valid response', 'updatedAt': 'invalid'},
      ),
      isNull,
    );
  });
}
