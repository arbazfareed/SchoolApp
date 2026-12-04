import 'package:school_system/data/models/mark_record.dart';

/// Valid class marks plus a count of malformed documents in the same query.
class TeacherMarksResult {
  TeacherMarksResult({
    required List<MarkRecord> records,
    required this.invalidRecordCount,
  }) : records = List<MarkRecord>.unmodifiable(records);

  final List<MarkRecord> records;
  final int invalidRecordCount;

  factory TeacherMarksResult.fromDocuments(
    Iterable<MapEntry<String, Map<String, dynamic>>> documents,
  ) {
    final records = <MarkRecord>[];
    var invalidCount = 0;
    for (final document in documents) {
      final record = MarkRecord.tryFromData(
        id: document.key,
        data: document.value,
      );
      if (record == null) {
        invalidCount++;
      } else {
        records.add(record);
      }
    }
    records.sort((a, b) => b.date.compareTo(a.date));
    return TeacherMarksResult(
      records: records,
      invalidRecordCount: invalidCount,
    );
  }
}
