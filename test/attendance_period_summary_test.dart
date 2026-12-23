import 'package:flutter_test/flutter_test.dart';
import '../lib/data/models/attendance_period_report.dart';
import '../lib/data/models/attendance_record.dart';
import '../lib/data/utils/attendance_period_summary_csv.dart';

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
  group('AttendancePeriodReport', () {
    test('groups weeks Monday through Sunday across month and year boundaries', () {
      final reports = AttendancePeriodReport.groupByWeek([
        record('s1', '2026-12-31', AttendanceStatus.present),
        record('s2', '2027-01-01', AttendanceStatus.late),
        record('s3', '2027-01-04', AttendanceStatus.absent),
      ]);

      expect(reports.map((report) => report.label), [
        '2026-12-28 — 2027-01-03',
        '2027-01-04 — 2027-01-10',
      ]);
      expect(reports.first.summary.present, 1);
      expect(reports.first.summary.late, 1);
      expect(reports.first.summary.percentage, 100);
      expect(reports.last.summary.absent, 1);
      expect(reports.last.summary.percentage, 0);
    });

    test('groups calendar months and handles leap-year February', () {
      final reports = AttendancePeriodReport.groupByMonth([
        record('s1', '2028-02-01', AttendanceStatus.present),
        record('s2', '2028-02-29', AttendanceStatus.excused),
        record('s3', '2028-03-01', AttendanceStatus.absent),
      ]);

      expect(reports.map((report) => report.label), [
        '2028-02-01 — 2028-02-29',
        '2028-03-01 — 2028-03-31',
      ]);
      expect(reports.first.summary.total, 2);
      expect(reports.first.summary.eligible, 1);
      expect(reports.first.summary.percentage, 100);
      expect(reports.last.summary.percentage, 0);
    });

    test('returns no period rows for empty records', () {
      expect(AttendancePeriodReport.groupByWeek([]), isEmpty);
      expect(AttendancePeriodReport.groupByMonth([]), isEmpty);
    });
  });

  group('period summary CSV exports', () {
    test('weekly export is chronological and excludes excused from rate denominator', () {
      final rows = encodeWeeklyAttendanceSummaryCsv([
        record('s1', '2026-12-07', AttendanceStatus.absent),
        record('s2', '2026-12-01', AttendanceStatus.present),
        record('s3', '2026-12-02', AttendanceStatus.excused),
        record('s4', '2026-12-08', AttendanceStatus.late),
      ]).split('\\r\\n');

      expect(rows, hasLength(3));
      expect(rows[1], contains('"2026-11-30","2026-12-06","2","1","0","1","0","2","1","50.0%"'));
      expect(rows[2], contains('"2026-12-07","2026-12-13","2","0","1","1","0","2","1","50.0%"'));
    });

    test('monthly export returns header only for empty records', () {
      final csv = encodeMonthlyAttendanceSummaryCsv([]);
      expect(csv.split('\\r\\n'), hasLength(1));
      expect(csv, contains('"Period Start","Period End"'));
    });
  });
}
