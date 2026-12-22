import 'package:flutter_test/flutter_test.dart';
import '../lib/data/models/attendance_daily_report.dart';
import '../lib/data/models/attendance_record.dart';

AttendanceRecord attendanceOn(String student, String date, AttendanceStatus status) =>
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
  group('AttendanceDailyReport', () {
    test('groups course records by date and sorts dates chronologically', () {
      final reports = AttendanceDailyReport.groupByDate([
        attendanceOn('student-a', '2026-12-03', AttendanceStatus.absent),
        attendanceOn('student-b', '2026-12-01', AttendanceStatus.present),
        attendanceOn('student-a', '2026-12-01', AttendanceStatus.late),
        attendanceOn('student-c', '2026-12-03', AttendanceStatus.excused),
      ]);

      expect(reports.map((report) => report.dateKey), [
        '2026-12-01',
        '2026-12-03',
      ]);
      expect(reports.first.records, hasLength(2));
      expect(reports.first.summary.present, 1);
      expect(reports.first.summary.late, 1);
      expect(reports.first.summary.percentage, 100);
      expect(reports.last.summary.absent, 1);
      expect(reports.last.summary.excused, 1);
      expect(reports.last.summary.eligible, 1);
      expect(reports.last.summary.percentage, 0);
    });

    test('returns no daily rows for an empty report', () {
      expect(AttendanceDailyReport.groupByDate([]), isEmpty);
    });
  });
}
