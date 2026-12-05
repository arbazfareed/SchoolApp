import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/mark_record.dart';
import 'package:school_system/presentation/screens/Admin/Reports/StudentsReport/student_progress_summary.dart';

MarkRecord mark({
  required String id,
  required String course,
  required double score,
  required double maximum,
  required DateTime date,
}) => MarkRecord(
  id: id,
  studentId: 'student-1',
  courseId: course,
  className: 'Grade 5',
  section: 'A',
  assessmentId: id,
  assessmentTitle: id,
  assessmentType: 'Test',
  teacherId: 'teacher-1',
  score: score,
  maxScore: maximum,
  date: date,
  createdAt: date,
  updatedAt: date,
);

void main() {
  group('StudentProgressSummary', () {
    test('uses weighted overall percentage and groups assessments by course', () {
      final summary = StudentProgressSummary([
        mark(id: 'math-1', course: 'Math', score: 8, maximum: 10, date: DateTime(2026, 2, 1)),
        mark(id: 'english-1', course: 'English', score: 15, maximum: 20, date: DateTime(2026, 2, 2)),
        mark(id: 'math-2', course: 'Math', score: 18, maximum: 20, date: DateTime(2026, 2, 3)),
      ]);

      expect(summary.assessmentCount, 3);
      expect(summary.earnedScore, 41);
      expect(summary.possibleScore, 50);
      expect(summary.percentage, 82);
      expect(summary.courseSummaries.map((item) => item.courseId), ['English', 'Math']);
      expect(summary.courseSummaries.last.percentage, closeTo(86.6667, 0.001));
      expect(summary.latest?.id, 'math-2');
    });

    test('returns no percentage when no assessments exist', () {
      final summary = StudentProgressSummary([]);

      expect(summary.assessmentCount, 0);
      expect(summary.percentage, isNull);
      expect(summary.latest, isNull);
      expect(summary.courseSummaries, isEmpty);
    });

    test('orders records chronologically regardless of input order', () {
      final summary = StudentProgressSummary([
        mark(id: 'later', course: 'Math', score: 9, maximum: 10, date: DateTime(2026, 3, 2)),
        mark(id: 'earlier', course: 'Math', score: 7, maximum: 10, date: DateTime(2026, 3, 1)),
      ]);

      expect(summary.records.map((item) => item.id), ['earlier', 'later']);
    });
  });
}
