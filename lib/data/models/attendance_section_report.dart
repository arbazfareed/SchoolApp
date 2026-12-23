import 'attendance_record.dart';
import 'attendance_report_summary.dart';

/// Attendance totals for one section within a class-wide admin report.
class AttendanceSectionReport {
  factory AttendanceSectionReport({
    required String section,
    required Iterable<AttendanceRecord> records,
  }) {
    final snapshot = List<AttendanceRecord>.of(records);
    return AttendanceSectionReport._(section, snapshot);
  }

  AttendanceSectionReport._(this.section, List<AttendanceRecord> records)
      : records = List<AttendanceRecord>.unmodifiable(records),
        summary = AttendanceReportSummary(records);

  final String section;
  final List<AttendanceRecord> records;
  final AttendanceReportSummary summary;

  static List<AttendanceSectionReport> groupBySection(
    Iterable<AttendanceRecord> records,
  ) {
    final grouped = <String, List<AttendanceRecord>>{};
    for (final record in records) {
      grouped.putIfAbsent(record.section, () => []).add(record);
    }
    final sections = grouped.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return sections
        .map((section) => AttendanceSectionReport(
              section: section,
              records: grouped[section]!,
            ))
        .toList(growable: false);
  }
}
