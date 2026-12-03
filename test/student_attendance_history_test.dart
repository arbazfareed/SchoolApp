import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/data/utils/student_attendance_history.dart';

AttendanceRecord record(
  String date,
  AttendanceStatus status, {
  String courseId = 'math',
}) =>
    AttendanceRecord(
      studentId: 'student-1',
      courseId: courseId,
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
      expect(result, isEmpty);
    });

    test('returns an empty list when there are no records', () {
      expect(studentAbsenceHistory([]), isEmpty);
    });
  });

  group('studentAttendanceDayStatus', () {
    test('classifies all present and late course records as attended', () {
      expect(
        studentAttendanceDayStatus([
          record('2026-12-01', AttendanceStatus.present),
          record('2026-12-01', AttendanceStatus.late, courseId: 'science'),
        ]),
        StudentAttendanceDayStatus.attended,
      );
    });

    test('classifies a day as absent only when every course is absent', () {
      expect(
        studentAttendanceDayStatus([
          record('2026-12-01', AttendanceStatus.absent),
          record('2026-12-01', AttendanceStatus.absent, courseId: 'science'),
        ]),
        StudentAttendanceDayStatus.absent,
      );
    });

    test('does not let present hide absent course records', () {
      expect(
        studentAttendanceDayStatus([
          record('2026-12-01', AttendanceStatus.present),
          record('2026-12-01', AttendanceStatus.absent, courseId: 'science'),
        ]),
        StudentAttendanceDayStatus.mixed,
      );
    });

    test('marks attended plus excused and absent plus excused as mixed', () {
      expect(
        studentAttendanceDayStatus([
          record('2026-12-01', AttendanceStatus.late),
          record('2026-12-01', AttendanceStatus.excused, courseId: 'science'),
        ]),
        StudentAttendanceDayStatus.mixed,
      );
      expect(
        studentAttendanceDayStatus([
          record('2026-12-01', AttendanceStatus.absent),
          record('2026-12-01', AttendanceStatus.excused, courseId: 'science'),
        ]),
        StudentAttendanceDayStatus.mixed,
      );
    });

    test('classifies all excused and empty days correctly', () {
      expect(
        studentAttendanceDayStatus([
          record('2026-12-01', AttendanceStatus.excused),
          record('2026-12-01', AttendanceStatus.excused, courseId: 'science'),
        ]),
        StudentAttendanceDayStatus.excused,
      );
      expect(
        studentAttendanceDayStatus([]),
        StudentAttendanceDayStatus.noRecords,
      );
    });
  });
}
