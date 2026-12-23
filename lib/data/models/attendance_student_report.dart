import 'attendance_record.dart';
import 'attendance_report_summary.dart';

/// Per-student roll-up for an admin report spanning one or more courses.
class AttendanceStudentReport {
  factory AttendanceStudentReport({
    required String studentId,
    required Iterable<AttendanceRecord> records,
  }) {
    final snapshot = List<AttendanceRecord>.of(records);
    return AttendanceStudentReport._(studentId, snapshot);
  }

  AttendanceStudentReport._(this.studentId, List<AttendanceRecord> records)
      : records = List<AttendanceRecord>.unmodifiable(records),
        summary = AttendanceReportSummary(records);

  final String studentId;
  final List<AttendanceRecord> records;
  final AttendanceReportSummary summary;

  static List<AttendanceStudentReport> groupByStudent(Iterable<AttendanceRecord> records) {
    final grouped = <String, List<AttendanceRecord>>{};
    for (final record in records) {
      grouped.putIfAbsent(record.studentId, () => []).add(record);
    }
    final result = grouped.entries
        .map((entry) => AttendanceStudentReport(studentId: entry.key, records: entry.value))
        .toList()
      ..sort((a, b) => a.studentId.toLowerCase().compareTo(b.studentId.toLowerCase()));
    return result;
  }
}

/// Human-readable label with a safe fallback for deleted or legacy profiles.
String attendanceStudentDisplayName(
  String studentId,
  Map<String, String> studentNames,
) {
  final name = studentNames[studentId]?.trim();
  return name == null || name.isEmpty ? 'Student record unavailable' : name;
}
