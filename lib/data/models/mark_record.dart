import 'package:cloud_firestore/cloud_firestore.dart';

class MarkRecord {
  final String id;
  final String studentId;
  final String courseId;
  final String className;
  final String section;
  final String assessmentId;
  final String assessmentTitle;
  final String assessmentType;
  final String teacherId;
  final double score;
  final double maxScore;
  final DateTime date;
  final DateTime createdAt;
  final DateTime updatedAt;

  MarkRecord({
    required this.id,
    required this.studentId,
    required this.courseId,
    required this.className,
    required this.section,
    required this.assessmentId,
    required this.assessmentTitle,
    required this.assessmentType,
    required this.teacherId,
    required this.score,
    required this.maxScore,
    required this.date,
    required this.createdAt,
    required this.updatedAt,
  });

  double get percentage => maxScore == 0 ? 0 : score / maxScore * 100;

  static void validateScore(double score, double maxScore) {
    if (!score.isFinite ||
        !maxScore.isFinite ||
        maxScore <= 0 ||
        score < 0 ||
        score > maxScore) {
      throw ArgumentError(
        'Score must be between zero and a positive maximum score.',
      );
    }
  }

  Map<String, dynamic> toFirestore() => {
        'studentId': studentId,
        'courseId': courseId,
        'class': className,
        'section': section,
        'assessmentId': assessmentId,
        'assessmentTitle': assessmentTitle,
        'assessmentType': assessmentType,
        'teacherId': teacherId,
        'score': score,
        'maxScore': maxScore,
        'date': Timestamp.fromDate(date),
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  /// Strict parser for callers that need malformed stored data surfaced.
  factory MarkRecord.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final record = tryFromFirestore(doc);
    if (record == null) {
      throw FormatException(
        'Mark record "${doc.id}" has missing or invalid fields.',
      );
    }
    return record;
  }

  /// Tolerant parser used by collection streams so one bad record cannot
  /// prevent valid student or class marks from being displayed.
  static MarkRecord? tryFromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return data == null ? null : tryFromData(id: doc.id, data: data);
  }

  /// Parses current Firestore values and legacy DateTime/ISO date values.
  static MarkRecord? tryFromData({
    required String id,
    required Map<String, dynamic> data,
  }) {
    String? requiredString(String key) {
      final value = data[key];
      if (value is! String || value.trim().isEmpty) return null;
      return value;
    }

    DateTime? readDate(Object? value) {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String) return DateTime.tryParse(value);
      return null;
    }

    final studentId = requiredString('studentId');
    final courseId = requiredString('courseId');
    final className = requiredString('class');
    final section = requiredString('section');
    final assessmentId = requiredString('assessmentId');
    final assessmentTitle = requiredString('assessmentTitle');
    final assessmentType = requiredString('assessmentType');
    final teacherId = requiredString('teacherId');
    final scoreValue = data['score'];
    final maxScoreValue = data['maxScore'];
    final score = scoreValue is num ? scoreValue.toDouble() : null;
    final maxScore =
        maxScoreValue is num ? maxScoreValue.toDouble() : null;
    final date = readDate(data['date']);
    final createdAt = readDate(data['createdAt']);
    final updatedAt = readDate(data['updatedAt']);

    if (id.trim().isEmpty ||
        studentId == null ||
        courseId == null ||
        className == null ||
        section == null ||
        assessmentId == null ||
        assessmentTitle == null ||
        assessmentType == null ||
        teacherId == null ||
        score == null ||
        maxScore == null ||
        date == null ||
        createdAt == null ||
        updatedAt == null) {
      return null;
    }

    try {
      validateScore(score, maxScore);
    } on ArgumentError {
      return null;
    }

    return MarkRecord(
      id: id,
      studentId: studentId,
      courseId: courseId,
      className: className,
      section: section,
      assessmentId: assessmentId,
      assessmentTitle: assessmentTitle,
      assessmentType: assessmentType,
      teacherId: teacherId,
      score: score,
      maxScore: maxScore,
      date: date,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
