import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/repositories/attendance_repository.dart';

void main() {
  group('AttendanceRangeQueryResult.fromDocumentData', () {
    final validRecord = <String, dynamic>{
      'studentId': 'student-1',
      'courseId': 'math',
      'class': 'Grade 1',
      'section': 'A',
      'dateKey': '2026-12-18',
      'status': 'present',
      'markedBy': 'teacher-1',
      'createdAt': DateTime(2026, 12, 18, 8),
      'updatedAt': DateTime(2026, 12, 18, 8),
      'note': null,
    };

    test('keeps valid records and counts malformed records', () {
      final result = AttendanceRangeQueryResult.fromDocumentData([
        MapEntry('valid-1', validRecord),
        MapEntry('unknown-status', {
          ...validRecord,
          'status': 'unknown-status',
        }),
        MapEntry('missing-student', {
          ...validRecord,
          'studentId': '',
        }),
      ]);

      expect(result.records, hasLength(1));
      expect(result.records.single.studentId, 'student-1');
      expect(result.records.single.status.name, 'present');
      expect(result.skippedInvalidRecords, 2);
      expect(result.skippedDuplicateRecords, 0);
      expect(result.duplicateRecordGroups, 0);
    });

    test('excludes every record in a duplicate student/course/date group', () {
      final result = AttendanceRangeQueryResult.fromDocumentData([
        MapEntry('legacy-doc-a', validRecord),
        MapEntry('legacy-doc-b', {
          ...validRecord,
          'status': 'absent',
        }),
        MapEntry('different-course', {
          ...validRecord,
          'courseId': 'science',
        }),
        MapEntry('different-date', {
          ...validRecord,
          'dateKey': '2026-12-19',
        }),
      ]);

      expect(result.records, hasLength(2));
      expect(result.records.map((record) => record.courseId), contains('science'));
      expect(result.records.map((record) => record.dateKey), contains('2026-12-19'));
      expect(result.skippedInvalidRecords, 0);
      expect(result.skippedDuplicateRecords, 2);
      expect(result.duplicateRecordGroups, 1);
    });

    test('course filter ignores duplicates belonging to other courses', () {
      final result = AttendanceRangeQueryResult.fromDocumentData([
        MapEntry('math-a', validRecord),
        MapEntry('math-b', {...validRecord, 'status': 'absent'}),
        MapEntry('science-a', {...validRecord, 'courseId': 'science'}),
        MapEntry('science-b', {
          ...validRecord,
          'courseId': 'science',
          'status': 'late',
        }),
      ], courseId: 'math');

      expect(result.records, isEmpty);
      expect(result.skippedDuplicateRecords, 2);
      expect(result.duplicateRecordGroups, 1);
    });

    test('retains invalid count when no valid record remains', () {
      final result = AttendanceRangeQueryResult.fromDocumentData([
        MapEntry('bad-date', {
          ...validRecord,
          'dateKey': '2026-02-30',
        }),
      ]);

      expect(result.records, isEmpty);
      expect(result.skippedInvalidRecords, 1);
      expect(result.skippedDuplicateRecords, 0);
      expect(result.duplicateRecordGroups, 0);
    });

    test('empty query result has no skipped records', () {
      final result = AttendanceRangeQueryResult.fromDocumentData([]);

      expect(result.records, isEmpty);
      expect(result.skippedInvalidRecords, 0);
      expect(result.skippedDuplicateRecords, 0);
      expect(result.duplicateRecordGroups, 0);
    });

    test('exposes an immutable record list', () {
      final result = AttendanceRangeQueryResult.fromDocumentData([
        MapEntry('valid-1', validRecord),
      ]);

      expect(
        () => result.records.add(result.records.single),
        throwsUnsupportedError,
      );
    });
  });
}
