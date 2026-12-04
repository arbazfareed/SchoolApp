import 'dart:convert';

import 'package:school_system/data/models/teacher_marks_result.dart';

/// Reuses an assessment stream across widget rebuilds and allows an explicit
/// retry to replace only the failed assessment subscription.
class TeacherMarksDataSource {
  TeacherMarksDataSource({
    required Stream<TeacherMarksResult> Function({
      required String courseId,
      required String className,
      required String section,
      required String assessmentId,
    }) watchMarks,
  }) : _watchMarks = watchMarks;

  final Stream<TeacherMarksResult> Function({
    required String courseId,
    required String className,
    required String section,
    required String assessmentId,
  }) _watchMarks;

  String? _cachedKey;
  Stream<TeacherMarksResult>? _cachedStream;

  String _key({
    required String courseId,
    required String className,
    required String section,
    required String assessmentId,
  }) =>
      jsonEncode([courseId, className, section, assessmentId]);

  Stream<TeacherMarksResult> marksFor({
    required String courseId,
    required String className,
    required String section,
    required String assessmentId,
  }) {
    final key = _key(
      courseId: courseId,
      className: className,
      section: section,
      assessmentId: assessmentId,
    );
    if (_cachedKey == key && _cachedStream != null) return _cachedStream!;
    _cachedKey = key;
    return _cachedStream = _watchMarks(
      courseId: courseId,
      className: className,
      section: section,
      assessmentId: assessmentId,
    );
  }

  void retryMarks({
    required String courseId,
    required String className,
    required String section,
    required String assessmentId,
  }) {
    final key = _key(
      courseId: courseId,
      className: className,
      section: section,
      assessmentId: assessmentId,
    );
    if (_cachedKey == key) {
      _cachedKey = null;
      _cachedStream = null;
    }
  }
}
