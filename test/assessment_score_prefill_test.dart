import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/mark_record.dart';
import 'package:school_system/data/utils/assessment_score_prefill.dart';

void main() {
  group('assessmentScoresByStudent', () {
    MarkRecord record(String studentId, double score) => MarkRecord(
          id: studentId,
          studentId: studentId,
          courseId: 'math',
          className: 'Grade 5',
          section: 'A',
          assessmentId: '20261203_exam_midterm',
          assessmentTitle: 'Midterm',
          assessmentType: 'Exam',
          teacherId: 'teacher-1',
          score: score,
          maxScore: 100,
          date: DateTime(2026, 12, 3),
          createdAt: DateTime(2026, 12, 3),
          updatedAt: DateTime(2026, 12, 3),
        );

    test('maps saved scores to their school student IDs', () {
      expect(
        assessmentScoresByStudent([record('student-a', 82), record('student-b', 91.5)]),
        {'student-a': '82.0', 'student-b': '91.5'},
      );
    });

    test('returns an empty map when the assessment has no saved scores', () {
      expect(assessmentScoresByStudent([]), isEmpty);
    });
  });
}
