import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/data/models/attendance_record.dart';

void main() {
  group('AttendanceRecord date key', () {
    test('pads month and day', () {
      expect(AttendanceRecord.dateKeyFor(DateTime(2026, 2, 3)), '2026-02-03');
    });

    test('formats year boundary dates', () {
      expect(AttendanceRecord.dateKeyFor(DateTime(2026, 12, 31)), '2026-12-31');
      expect(AttendanceRecord.dateKeyFor(DateTime(2027, 1, 1)), '2027-01-01');
    });

    test('uses calendar date values without time components', () {
      expect(
        AttendanceRecord.dateKeyFor(DateTime(2026, 9, 8, 23, 59)),
        '2026-09-08',
      );
    });
  });

  group('AttendanceRecord safe Firestore parsing', () {
    final createdAt = DateTime(2026, 12, 1, 8);
    final updatedAt = DateTime(2026, 12, 1, 9);

    Map<String, dynamic> validData() => {
          'studentId': 'student-1',
          'courseId': 'math',
          'class': 'Grade 5',
          'section': 'A',
          'dateKey': '2026-12-01',
          'status': 'present',
          'markedBy': 'teacher-1',
          'createdAt': Timestamp.fromDate(createdAt),
          'updatedAt': Timestamp.fromDate(updatedAt),
          'note': null,
        };

    test('parses a valid Firestore record', () {
      final record = AttendanceRecord.tryFromData(validData());

      expect(record, isNotNull);
      expect(record!.studentId, 'student-1');
      expect(record.status, AttendanceStatus.present);
      expect(record.createdAt, createdAt);
      expect(record.updatedAt, updatedAt);
    });

    test('accepts legacy DateTime and ISO timestamp values', () {
      final data = validData()
        ..['createdAt'] = createdAt
        ..['updatedAt'] = updatedAt.toIso8601String();

      final record = AttendanceRecord.tryFromData(data);

      expect(record, isNotNull);
      expect(record!.createdAt, createdAt);
      expect(record.updatedAt, updatedAt);
    });

    test('rejects an unknown status instead of throwing an enum error', () {
      expect(
        AttendanceRecord.tryFromData({...validData(), 'status': 'holiday'}),
        isNull,
      );
    });

    test('rejects missing required fields', () {
      final data = validData()..remove('studentId');
      expect(AttendanceRecord.tryFromData(data), isNull);
    });

    test('rejects invalid calendar dates', () {
      expect(
        AttendanceRecord.tryFromData({...validData(), 'dateKey': '2026-02-30'}),
        isNull,
      );
    });

    test('rejects malformed timestamps and notes', () {
      expect(
        AttendanceRecord.tryFromData({...validData(), 'createdAt': 'not-a-date'}),
        isNull,
      );
      expect(
        AttendanceRecord.tryFromData({...validData(), 'note': 42}),
        isNull,
      );
    });

    test('round-trips current records through Firestore-shaped data', () {
      final original = AttendanceRecord.tryFromData(validData())!;
      final restored = AttendanceRecord.tryFromData(original.toFirestore());

      expect(restored, isNotNull);
      expect(restored!.id, original.id);
      expect(restored.status, original.status);
      expect(restored.note, original.note);
    });
  });
}
