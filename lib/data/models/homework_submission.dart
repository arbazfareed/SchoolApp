import 'package:cloud_firestore/cloud_firestore.dart';

/// A student's text response to one published homework assignment.
class HomeworkSubmission {
  const HomeworkSubmission({
    required this.id,
    required this.homeworkId,
    required this.studentId,
    required this.authUid,
    required this.className,
    required this.section,
    required this.courseId,
    required this.response,
    required this.submittedAt,
    required this.updatedAt,
  });

  final String id;
  final String homeworkId;
  final String studentId;
  final String authUid;
  final String className;
  final String section;
  final String courseId;
  final String response;
  final DateTime submittedAt;
  final DateTime updatedAt;

  bool get isValid =>
      id.trim().isNotEmpty &&
      homeworkId.trim().isNotEmpty &&
      studentId.trim().isNotEmpty &&
      authUid.trim().isNotEmpty &&
      className.trim().isNotEmpty &&
      section.trim().isNotEmpty &&
      courseId.trim().isNotEmpty &&
      response.trim().isNotEmpty &&
      response.length <= 5000;

  Map<String, dynamic> toFirestore() => {
        'homeworkId': homeworkId,
        'studentId': studentId,
        'authUid': authUid,
        'class': className,
        'section': section,
        'courseId': courseId,
        'response': response,
        'submittedAt': Timestamp.fromDate(submittedAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  static HomeworkSubmission? tryFromFirestore({
    required String id,
    required Map<String, dynamic> data,
  }) {
    final homeworkId = data['homeworkId'];
    final studentId = data['studentId'];
    final authUid = data['authUid'];
    final className = data['class'];
    final section = data['section'];
    final courseId = data['courseId'];
    final response = data['response'];
    final submittedAt = _date(data['submittedAt']);
    final updatedAt = _date(data['updatedAt']);
    if ([homeworkId, studentId, authUid, className, section, courseId, response]
            .any((value) => value is! String) ||
        submittedAt == null ||
        updatedAt == null) {
      return null;
    }
    final submission = HomeworkSubmission(
      id: id,
      homeworkId: homeworkId as String,
      studentId: studentId as String,
      authUid: authUid as String,
      className: className as String,
      section: section as String,
      courseId: courseId as String,
      response: response as String,
      submittedAt: submittedAt,
      updatedAt: updatedAt,
    );
    return submission.isValid ? submission : null;
  }

  static DateTime? _date(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
