import '../repositories/absence_followup_repository.dart';
import 'csv_encoder.dart';

/// Exports only follow-up records that were actually saved by an administrator.
String encodeAbsenceFollowupCsv(
  Iterable<AbsenceFollowup> followups, {
  Map<String, String> studentNames = const {},
}) {
  final sorted = followups.toList()
    ..sort((a, b) {
      final date = a.dateKey.compareTo(b.dateKey);
      return date != 0 ? date : a.studentId.compareTo(b.studentId);
    });
  return encodeCsvRows([
    [
      'Student Name',
      'Student ID',
      'Class',
      'Section',
      'Absence Date',
      'Call Recorded At',
      'Recorded By',
      'Parent/Guardian Reason',
    ],
    ...sorted.map((item) => [
          studentNames[item.studentId]?.trim().isNotEmpty == true
              ? studentNames[item.studentId]!.trim()
              : 'Student record unavailable',
          item.studentId,
          item.className,
          item.section,
          item.dateKey,
          item.calledAt.toIso8601String(),
          item.calledBy,
          item.reason,
        ]),
  ]);
}
