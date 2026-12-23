import '../models/attendance_period_report.dart';
import '../models/attendance_record.dart';
import 'csv_encoder.dart';

String _encodePeriodRows(Iterable<AttendancePeriodReport> reports) =>
    encodeCsvRows([
      [
        'Period Start',
        'Period End',
        'Attendance Entries',
        'Present',
        'Late',
        'Absent',
        'Excused',
        'Eligible Records',
        'Attended',
        'Attendance Rate',
      ],
      ...reports.map((report) {
        final summary = report.summary;
        return [
          AttendanceRecord.dateKeyFor(report.start),
          AttendanceRecord.dateKeyFor(report.end),
          summary.total,
          summary.present,
          summary.late,
          summary.absent,
          summary.excused,
          summary.eligible,
          summary.attended,
          summary.percentage == null
              ? 'N/A'
              : '${summary.percentage!.toStringAsFixed(1)}%',
        ];
      }),
    ]);

/// Exports calendar-week totals (Monday through Sunday).
String encodeWeeklyAttendanceSummaryCsv(Iterable<AttendanceRecord> records) =>
    _encodePeriodRows(AttendancePeriodReport.groupByWeek(records));

/// Exports calendar-month totals, including partial months in custom ranges.
String encodeMonthlyAttendanceSummaryCsv(Iterable<AttendanceRecord> records) =>
    _encodePeriodRows(AttendancePeriodReport.groupByMonth(records));
