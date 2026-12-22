import '../models/attendance_daily_report.dart';
import '../models/attendance_record.dart';
import 'csv_encoder.dart';

/// Builds a compact, date-level CSV without changing the detailed record export.
String encodeDailyAttendanceSummaryCsv(Iterable<AttendanceRecord> records) {
  final dailyReports = AttendanceDailyReport.groupByDate(records);
  return encodeCsvRows([
    [
      'Date',
      'Attendance Entries',
      'Present',
      'Late',
      'Absent',
      'Excused',
      'Eligible Records',
      'Attended',
      'Attendance Rate',
    ],
    ...dailyReports.map((day) {
      final summary = day.summary;
      return [
        day.dateKey,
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
}
