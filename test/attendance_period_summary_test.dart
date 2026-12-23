import 'package:flutter_test/flutter_test.dart';
import '../lib/data/models/attendance_period_report.dart';
import '../lib/data/models/attendance_daily_report.dart';
import '../lib/data/models/attendance_report_summary.dart';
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
      ]).split('\r\n');

      expect(rows, hasLength(3));
      expect(rows[1], contains('"2026-11-30","2026-12-06","2","1","0","0","1","1","1","100.0%"'));
      expect(rows[2], contains('"2026-12-07","2026-12-13","2","0","1","1","0","2","1","50.0%"'));
    });

    test('monthly export returns header only for empty records', () {
      final csv = encodeMonthlyAttendanceSummaryCsv([]);
      expect(csv.split('\r\n'), hasLength(1));
      expect(csv, contains('"Period Start","Period End"'));
    });
  });

  group('attendance summary reconciliation', () {
    test('daily, weekly and monthly totals reconcile to the same source records', () {
      final records = [
        record('s1', '2026-12-31', AttendanceStatus.present),
        record('s2', '2027-01-01', AttendanceStatus.late),
        record('s3', '2027-01-02', AttendanceStatus.absent),
        record('s4', '2027-01-03', AttendanceStatus.excused),
        record('s5', '2027-01-04', AttendanceStatus.present),
        record('s6', '2027-02-01', AttendanceStatus.absent),
      ];
      final overall = AttendanceReportSummary(records);

      void expectReconciles(Iterable<AttendanceReportSummary> summaries) {
        final rows = summaries.toList();
        expect(rows.fold<int>(0, (sum, s) => sum + s.total), overall.total);
        expect(rows.fold<int>(0, (sum, s) => sum + s.present), overall.present);
        expect(rows.fold<int>(0, (sum, s) => sum + s.late), overall.late);
        expect(rows.fold<int>(0, (sum, s) => sum + s.absent), overall.absent);
        expect(rows.fold<int>(0, (sum, s) => sum + s.excused), overall.excused);
        expect(rows.fold<int>(0, (sum, s) => sum + s.eligible), overall.eligible);
        expect(rows.fold<int>(0, (sum, s) => sum + s.attended), overall.attended);
      }

      expectReconciles(
        AttendanceDailyReport.groupByDate(records).map((day) => day.summary),
      );
      expectReconciles(
        AttendancePeriodReport.groupByWeek(records).map((week) => week.summary),
      );
      expectReconciles(
        AttendancePeriodReport.groupByMonth(records).map((month) => month.summary),
      );
    });

    test('partial custom-range records stay in selected range when grouped', () {
      // These are the records returned by the inclusive custom-date query.
      final selectedRangeRecords = [
        record('s1', '2027-01-30', AttendanceStatus.present),
        record('s2', '2027-01-31', AttendanceStatus.absent),
        record('s3', '2027-02-01', AttendanceStatus.late),
        record('s4', '2027-02-02', AttendanceStatus.excused),
      ];

      final weeks = AttendancePeriodReport.groupByWeek(selectedRangeRecords);
      final months = AttendancePeriodReport.groupByMonth(selectedRangeRecords);

      expect(weeks.fold<int>(0, (sum, week) => sum + week.summary.total), 4);
      expect(months.map((month) => month.summary.total), [2, 2]);
      expect(
        [...weeks.expand((week) => week.records), ...months.expand((month) => month.records)]
            .where((item) => item.dateKey.compareTo('2027-01-30') < 0 ||
                item.dateKey.compareTo('2027-02-02') > 0),
        isEmpty,
      );
    });
  });

}
