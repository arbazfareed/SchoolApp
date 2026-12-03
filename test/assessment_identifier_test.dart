import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/utils/assessment_identifier.dart';

void main() {
  group('assessmentIdentifier', () {
    final date = DateTime(2026, 12, 3, 15, 30);

    test('is stable for repeated saves of the same assessment', () {
      final first = assessmentIdentifier(title: 'Midterm Exam', type: 'Exam', date: date);
      final retry = assessmentIdentifier(title: 'Midterm Exam', type: 'Exam', date: date);
      expect(retry, first);
      expect(first, '20261203_exam_midterm_exam');
    });

    test('normalizes whitespace and punctuation', () {
      expect(
        assessmentIdentifier(title: '  Unit  2 / Quiz! ', type: 'Class Test', date: date),
        '20261203_class_test_unit_2_quiz',
      );
    });

    test('separates assessments by date and type', () {
      final original = assessmentIdentifier(title: 'Revision', type: 'Quiz', date: date);
      expect(
        assessmentIdentifier(title: 'Revision', type: 'Quiz', date: DateTime(2026, 12, 4)),
        isNot(original),
      );
      expect(
        assessmentIdentifier(title: 'Revision', type: 'Exam', date: date),
        isNot(original),
      );
    });

    test('rejects empty title or type', () {
      expect(() => assessmentIdentifier(title: ' ', type: 'Exam', date: date), throwsArgumentError);
      expect(() => assessmentIdentifier(title: 'Midterm', type: '', date: date), throwsArgumentError);
    });

    test('keeps the generated ID within Firestore rule length limit', () {
      final id = assessmentIdentifier(title: 'A' * 200, type: 'Exam', date: date);
      expect(id.length, lessThanOrEqualTo(100));
    });
  });
}
