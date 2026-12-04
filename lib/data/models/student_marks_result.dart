import 'mark_record.dart';

/// A student's valid marks plus the number of records rejected during parsing.
///
/// The count is derived only from the already-authorized student query; it
/// contains no document IDs or data from other students.
class StudentMarksResult {
  const StudentMarksResult({
    required this.records,
    required this.invalidRecordCount,
  }) : assert(invalidRecordCount >= 0);

  final List<MarkRecord> records;
  final int invalidRecordCount;
}
