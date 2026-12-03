import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/mark_record.dart';

void main() {
  group('Marks validation', () {
    test('accepts valid scores', () {
      MarkRecord.validateScore(0, 100);
      MarkRecord.validateScore(100, 100);
      MarkRecord.validateScore(37.5, 50);
    });

    test('rejects negative scores', () {
      expect(() => MarkRecord.validateScore(-1, 10), throwsArgumentError);
    });

    test('rejects scores above maximum', () {
      expect(() => MarkRecord.validateScore(11, 10), throwsArgumentError);
    });

    test('rejects invalid maximum', () {
      expect(() => MarkRecord.validateScore(0, 0), throwsArgumentError);
      expect(() => MarkRecord.validateScore(0, double.infinity),
          throwsArgumentError);
    });

    test('rejects NaN', () {
      expect(() => MarkRecord.validateScore(double.nan, 10),
          throwsArgumentError);
    });
  });

  group('MarkRecord parsing', () {
    final date = DateTime.utc(2026, 12, 3);
    Map<String, dynamic> validData() => {
          'studentId': 'student-1',
          'courseId': 'math',
          'class': 'Grade 5',
          'section': 'A',
          'assessmentId': 'exam-1',
          'assessmentTitle': 'Midterm',
          'assessmentType': 'exam',
          'teacherId': 'teacher-1',
          'score': 42,
          'maxScore': 50,
          'date': Timestamp.fromDate(date),
          'createdAt': Timestamp.fromDate(date),
          'updatedAt': Timestamp.fromDate(date),
        };

    test('parses a valid Firestore-shaped record', () {
      final record = MarkRecord.tryFromData(
        id: 'student-1_math_exam-1',
        data: validData(),
      );

      expect(record, isNotNull);
      expect(record!.score, 42);
      expect(record.maxScore, 50);
      expect(record.percentage, 84);
      expect(record.date.isAtSameMomentAs(date), isTrue);
    });

    test('accepts legacy DateTime and ISO timestamp values', () {
      final data = validData()
        ..['date'] = date
        ..['createdAt'] = date.toIso8601String()
        ..['updatedAt'] = date;

      expect(
        MarkRecord.tryFromData(id: 'mark-1', data: data),
        isNotNull,
      );
    });

    test('rejects missing required fields', () {
      final data = validData()..remove('assessmentTitle');
      expect(
        MarkRecord.tryFromData(id: 'mark-1', data: data),
        isNull,
      );
    });

    test('rejects malformed numeric values and invalid scores', () {
      for (final value in <Object?>['42', double.nan, double.infinity, -1]) {
        final data = validData()..['score'] = value;
        expect(
          MarkRecord.tryFromData(id: 'mark-1', data: data),
          isNull,
        );
      }
    });

    test('rejects score greater than maximum and non-positive maximum', () {
      final tooHigh = validData()..['score'] = 51;
      final zeroMaximum = validData()..['maxScore'] = 0;

      expect(MarkRecord.tryFromData(id: 'mark-1', data: tooHigh), isNull);
      expect(
        MarkRecord.tryFromData(id: 'mark-1', data: zeroMaximum),
        isNull,
      );
    });

    test('rejects invalid timestamp fields', () {
      final data = validData()..['updatedAt'] = 'not-a-date';
      expect(
        MarkRecord.tryFromData(id: 'mark-1', data: data),
        isNull,
      );
    });

    test('serializes and parses a record without losing values', () {
      final record = MarkRecord.tryFromData(
        id: 'student-1_math_exam-1',
        data: validData(),
      )!;
      final restored = MarkRecord.tryFromData(
        id: record.id,
        data: record.toFirestore(),
      );

      expect(restored, isNotNull);
      expect(restored!.studentId, record.studentId);
      expect(restored.score, record.score);
      expect(restored.maxScore, record.maxScore);
      expect(restored.assessmentId, record.assessmentId);
    });
  });
}
