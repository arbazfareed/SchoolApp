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

  /// Parses documents from the already student-scoped query.
  ///
  /// Keeping this transformation independent of Firestore snapshots makes
  /// malformed-record accounting deterministic and directly testable.
  factory StudentMarksResult.fromDocuments(
    Iterable<MapEntry<String, Map<String, dynamic>>> documents,
  ) {
    final records = <MarkRecord>[];
    var invalidRecordCount = 0;
    for (final document in documents) {
      final record = MarkRecord.tryFromData(
        id: document.key,
        data: document.value,
      );
      if (record == null) {
        invalidRecordCount++;
      } else {
        records.add(record);
      }
    }
    records.sort((a, b) => b.date.compareTo(a.date));
    return StudentMarksResult(
      records: List.unmodifiable(records),
      invalidRecordCount: invalidRecordCount,
    );
  }

  final List<MarkRecord> records;
  final int invalidRecordCount;
}
