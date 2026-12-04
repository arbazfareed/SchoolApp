import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/student_marks_result.dart';

Map<String, dynamic> _validMark({
  required String studentId,
  required String title,
  required double score,
  required DateTime date,
}) =>
    {
      'studentId': studentId,
      'courseId': 'math',
      'class': 'Grade 8',
      'section': 'A',
      'assessmentId': title.toLowerCase().replaceAll(' ', '-'),
      'assessmentTitle': title,
      'assessmentType': 'Quiz',
      'teacherId': 'teacher-1',
      'score': score,
      'maxScore': 10,
      'date': Timestamp.fromDate(date),
      'createdAt': Timestamp.fromDate(date),
      'updatedAt': Timestamp.fromDate(date),
    };

void main() {
  group('StudentMarksResult.fromDocuments', () {
    test('keeps valid records and counts malformed documents', () {
      final older = DateTime(2026, 11, 1);
      final newer = DateTime(2026, 12, 1);
      final result = StudentMarksResult.fromDocuments([
        MapEntry('valid-old', _validMark(
          studentId: 'student-1',
          title: 'Older test',
          score: 7,
          date: older,
        )),
        const MapEntry('missing-score', {
          'studentId': 'student-1',
          'courseId': 'math',
        }),
        MapEntry('valid-new', _validMark(
          studentId: 'student-1',
          title: 'Newer test',
          score: 9,
          date: newer,
        )),
        MapEntry('out-of-range', {
          ..._validMark(
            studentId: 'student-1',
            title: 'Invalid score',
            score: 8,
            date: newer,
          ),
          'score': 11,
        }),
      ]);

      expect(result.invalidRecordCount, 2);
      expect(result.records.map((record) => record.id),
          ['valid-new', 'valid-old']);
      expect(result.records.map((record) => record.score), [9, 7]);
      expect(() => result.records.add(result.records.first),
          throwsUnsupportedError);
    });

    test('counts every document when all records are malformed', () {
      final result = StudentMarksResult.fromDocuments([
        const MapEntry('bad-one', {'studentId': 'student-1'}),
        const MapEntry('bad-two', {'score': 'not-a-number'}),
      ]);

      expect(result.records, isEmpty);
      expect(result.invalidRecordCount, 2);
    });

    test('returns an empty result when the scoped query has no documents', () {
      final result =
          StudentMarksResult.fromDocuments(const <MapEntry<String, Map<String, dynamic>>>[]);

      expect(result.records, isEmpty);
      expect(result.invalidRecordCount, 0);
    });
  });
}
