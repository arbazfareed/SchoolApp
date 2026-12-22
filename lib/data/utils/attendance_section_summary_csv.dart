import '../models/attendance_record.dart';
import '../models/attendance_section_report.dart';
import 'csv_encoder.dart';

/// Builds section-level totals for an all-sections admin attendance report.
String encodeSectionAttendanceSummaryCsv(Iterable<AttendanceRecord> records) {
  final sectionReports = AttendanceSectionReport.groupBySection(records);
  return encodeCsvRows([
    [
      'Section',
      'Attendance Entries',
      'Present',
      'Late',
      'Absent',
      'Excused',
      'Eligible Records',
      'Attended',
      'Attendance Rate',
    ],
    ...sectionReports.map((section) {
      final summary = section.summary;
      return [
        section.section,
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
