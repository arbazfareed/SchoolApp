import '../models/attendance_record.dart';
import '../models/attendance_student_report.dart';
import 'csv_encoder.dart';

/// Builds one row per student from the already-loaded report records.
/// Missing profile names fall back to a stable label; student IDs are retained.
String encodeStudentAttendanceSummaryCsv(
  Iterable<AttendanceRecord> records, {
  Map<String, String> studentNames = const {},
}) {
  final reports = AttendanceStudentReport.groupByStudent(records);
  return encodeCsvRows([
    [
      'Student Name',
      'Student ID',
      'Class',
      'Sections',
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
      final classes = report.records.map((record) => record.className).toSet().toList()
        ..sort();
      final sections = report.records.map((record) => record.section).toSet().toList()
        ..sort();
      return [
        attendanceStudentDisplayName(report.studentId, studentNames),
        report.studentId,
        classes.join(', '),
        sections.join(', '),
        summary.total,
        summary.present,
        summary.late,
        summary.absent,
        summary.excused,
        summary.eligible,
        summary.attended,
        summary.percentage == null
            ? 'N/A'
            : summary.percentage!.toStringAsFixed(1) + '%',
      ];
    }),
  ]);
}
