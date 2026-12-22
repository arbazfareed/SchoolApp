import 'package:flutter_test/flutter_test.dart';
import '../lib/data/models/attendance_record.dart';
import '../lib/data/utils/attendance_daily_summary_csv.dart';

AttendanceRecord record(String student, String date, AttendanceStatus status) =>
    AttendanceRecord(
      studentId: student,
      courseId: 'course-1',
      className: 'Grade 8',
      section: 'A',
      dateKey: date,
      status: status,
      markedBy: 'teacher-1',
      createdAt: DateTime.parse(date),
      updatedAt: DateTime.parse(date),
    );

void main() {
  group('encodeDailyAttendanceSummaryCsv', () {
    test('exports chronological daily totals and attendance rates', () {
      final csv = encodeDailyAttendanceSummaryCsv([
        record('student-a', '2026-12-03', AttendanceStatus.absent),
        record('student-b', '2026-12-01', AttendanceStatus.present),
        record('student-c', '2026-12-01', AttendanceStatus.excused),
        record('student-d', '2026-12-03', AttendanceStatus.late),
      ]);

      final rows = csv.split('\r\n');
      expect(rows, hasLength(3));
      expect(rows[0], contains('"Date","Attendance Entries"'));
      expect(rows[1], contains('"2026-12-01","2","1","0","0","1","1","1","100.0%"'));
      expect(rows[2], contains('"2026-12-03","2","0","1","1","0","2","1","50.0%"'));
    });

    test('exports header only when there are no records', () {
      final csv = encodeDailyAttendanceSummaryCsv([]);
      expect(csv.split('\r\n'), hasLength(1));
      expect(csv, contains('"Attendance Rate"'));
    });
  });
}
