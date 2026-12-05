import 'package:school_system/data/models/mark_record.dart';

/// Weighted academic progress derived only from one student's valid mark records.
class StudentProgressSummary {
  StudentProgressSummary(Iterable<MarkRecord> source)
      : records = List.unmodifiable(
          source.toList()..sort((a, b) => a.date.compareTo(b.date)),
        ) {
    var scoreTotal = 0.0;
    var maximumTotal = 0.0;
    final grouped = <String, List<MarkRecord>>{};
    for (final record in records) {
      scoreTotal += record.score;
      maximumTotal += record.maxScore;
      grouped.putIfAbsent(record.courseId, () => []).add(record);
    }
    earnedScore = scoreTotal;
    possibleScore = maximumTotal;
    courseSummaries = List.unmodifiable(
      grouped.entries.map((entry) => CourseProgressSummary(entry.key, entry.value)).toList()
        ..sort((a, b) => a.courseId.toLowerCase().compareTo(b.courseId.toLowerCase())),
    );
  }

  final List<MarkRecord> records;
  late final double earnedScore;
  late final double possibleScore;
  late final List<CourseProgressSummary> courseSummaries;

  int get assessmentCount => records.length;
  double? get percentage =>
      possibleScore <= 0 ? null : earnedScore / possibleScore * 100;
  MarkRecord? get latest => records.isEmpty ? null : records.last;
}

class CourseProgressSummary {
  CourseProgressSummary(this.courseId, Iterable<MarkRecord> source)
      : records = List.unmodifiable(source.toList()) {
    earnedScore = records.fold<double>(0, (sum, item) => sum + item.score);
    possibleScore = records.fold<double>(0, (sum, item) => sum + item.maxScore);
  }

  final String courseId;
  final List<MarkRecord> records;
  late final double earnedScore;
  late final double possibleScore;
  double? get percentage =>
      possibleScore <= 0 ? null : earnedScore / possibleScore * 100;
}
