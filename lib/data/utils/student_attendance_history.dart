import 'package:school_system/data/models/attendance_record.dart';

/// Returns every recorded absence, newest first, independent of the current week.
List<AttendanceRecord> studentAbsenceHistory(
  Iterable<AttendanceRecord> records,
) {
  final absences = records
      .where((record) => record.status == AttendanceStatus.absent)
      .toList(growable: false);
  return absences.toList()..sort((a, b) => b.dateKey.compareTo(a.dateKey));
}
