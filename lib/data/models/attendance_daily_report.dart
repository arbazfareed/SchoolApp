import 'attendance_record.dart';
import 'attendance_report_summary.dart';

/// Attendance totals for one school-local calendar date across all selected
/// courses in an Admin Attendance Report.
class AttendanceDailyReport {
  factory AttendanceDailyReport({
    required String dateKey,
    required Iterable<AttendanceRecord> records,
  }) {
    final snapshot = List<AttendanceRecord>.of(records);
    return AttendanceDailyReport._(dateKey, snapshot);
  }

  AttendanceDailyReport._(this.dateKey, List<AttendanceRecord> records)
      : records = List<AttendanceRecord>.unmodifiable(records),
        summary = AttendanceReportSummary(records);

  final String dateKey;
  final List<AttendanceRecord> records;
  final AttendanceReportSummary summary;

  /// Groups records by their validated YYYY-MM-DD key in chronological order.
  static List<AttendanceDailyReport> groupByDate(
    Iterable<AttendanceRecord> records,
  ) {
    final grouped = <String, List<AttendanceRecord>>{};
    for (final record in records) {
      grouped.putIfAbsent(record.dateKey, () => []).add(record);
    }
    final dates = grouped.keys.toList()..sort();
    return dates
        .map((dateKey) => AttendanceDailyReport(
              dateKey: dateKey,
              records: grouped[dateKey]!,
            ))
        .toList(growable: false);
  }
}
