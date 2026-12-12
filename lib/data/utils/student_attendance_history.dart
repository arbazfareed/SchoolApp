import 'package:school_system/data/models/attendance_record.dart';

/// A day may contain several course-level attendance records. Summarize them
/// without allowing one present course to hide an absence in another course.
enum StudentAttendanceDayStatus {
  noRecords,
  attended,
  absent,
  excused,
  mixed,
}

StudentAttendanceDayStatus studentAttendanceDayStatus(
  Iterable<AttendanceRecord> records,
) {
  var hasAttended = false;
  var hasAbsent = false;
  var hasExcused = false;

  for (final record in records) {
    switch (record.status) {
      case AttendanceStatus.present:
      case AttendanceStatus.late:
        hasAttended = true;
      case AttendanceStatus.absent:
        hasAbsent = true;
      case AttendanceStatus.excused:
        hasExcused = true;
    }
  }

  final categories = [hasAttended, hasAbsent, hasExcused]
      .where((value) => value)
      .length;
  if (categories == 0) return StudentAttendanceDayStatus.noRecords;
  if (categories > 1) return StudentAttendanceDayStatus.mixed;
  if (hasAbsent) return StudentAttendanceDayStatus.absent;
  if (hasExcused) return StudentAttendanceDayStatus.excused;
  return StudentAttendanceDayStatus.attended;
}

/// Returns every recorded course-level absence, newest first.
List<AttendanceRecord> studentAbsenceHistory(
  Iterable<AttendanceRecord> records,
) {
  final absences = records
      .where((record) => record.status == AttendanceStatus.absent)
      .toList(growable: false);
  return absences.toList()..sort((a, b) => b.dateKey.compareTo(a.dateKey));
}

/// Returns every month represented by attendance records, newest first.
/// Invalid or non-calendar date keys are ignored rather than creating
/// misleading groups.
List<DateTime> studentAttendanceRecordedMonths(
  Iterable<AttendanceRecord> records,
) {
  final monthsByKey = <String, DateTime>{};
  final dateKeyPattern = RegExp(r'^([0-9]{4})-([0-9]{2})-([0-9]{2})$');

  for (final record in records) {
    final match = dateKeyPattern.firstMatch(record.dateKey);
    if (match == null) continue;

    final year = int.parse(match.group(1)!);
    final monthNumber = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final date = DateTime.tryParse(record.dateKey);
    if (date == null ||
        date.year != year ||
        date.month != monthNumber ||
        date.day != day) {
      continue;
    }

    final month = DateTime(year, monthNumber);
    final key = '${month.year}-${month.month.toString().padLeft(2, '0')}';
    monthsByKey[key] = month;
  }

  return monthsByKey.values.toList()
    ..sort((a, b) => b.compareTo(a));
}
