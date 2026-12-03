import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/data/utils/student_attendance_history.dart';

AttendanceRecord record(String date, AttendanceStatus status) => AttendanceRecord(
      studentId: 'student-1',
      courseId: 'math',
      className: 'Grade 5',
      section: 'A',
      dateKey: date,
      status: status,
      markedBy: 'teacher-1',
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

void main() {
  group('studentAbsenceHistory', () {
    test('includes absences from before the current week', () {
      final result = studentAbsenceHistory([
        record('2026-11-02', AttendanceStatus.absent),
        record('2026-12-01', AttendanceStatus.present),
        record('2026-11-30', AttendanceStatus.absent),
      ]);

      expect(result.map((item) => item.dateKey), ['2026-11-30', '2026-11-02']);
    });

    test('excludes present, late and excused records', () {
      final result = studentAbsenceHistory([
        record('2026-12-01', AttendanceStatus.present),
        record('2026-12-02', AttendanceStatus.late),
        record('2026-12-03', AttendanceStatus.excused),
      ]);
n      expect(result, isEmpty);
    });

    test('returns an empty list when there are no records', () {
      expect(studentAbsenceHistory([]), isEmpty);
    });
  });
}
