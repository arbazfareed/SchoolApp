import 'attendance_record.dart';

/// Consistent attendance statistics for reports. Excused entries are excluded
/// from the attendance-rate denominator and are not counted as attended.
class AttendanceReportSummary {
  factory AttendanceReportSummary(Iterable<AttendanceRecord> records) {
    final snapshot = List<AttendanceRecord>.of(records);
    return AttendanceReportSummary._(snapshot);
  }

  AttendanceReportSummary._(List<AttendanceRecord> records)
      : total = records.length,
        present = records.where((r) => r.status == AttendanceStatus.present).length,
        absent = records.where((r) => r.status == AttendanceStatus.absent).length,
        late = records.where((r) => r.status == AttendanceStatus.late).length,
        excused = records.where((r) => r.status == AttendanceStatus.excused).length;

  final int total, present, absent, late, excused;
  int get eligible => present + absent + late;
  int get attended => present + late;
  double? get percentage => eligible == 0 ? null : 100 * attended / eligible;
}
