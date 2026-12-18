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
    });

    test('empty query result has no skipped records', () {
      final result = AttendanceRangeQueryResult.fromDocumentData([]);

      expect(result.records, isEmpty);
      expect(result.skippedInvalidRecords, 0);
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
