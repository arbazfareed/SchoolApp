import '../models/mark_record.dart';

/// Converts existing assessment records into editable score-field values.
Map<String, String> assessmentScoresByStudent(Iterable<MarkRecord> records) {
  return {
    for (final record in records) record.studentId: record.score.toString(),
  };
}
