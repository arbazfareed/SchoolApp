import 'package:school_system/data/models/student_marks_result.dart';

/// Caches identity futures and marks streams for the lifetime of a screen.
///
/// Rebuilds must not start another Firestore read or replace an active stream.
/// Explicit retry methods invalidate only the failed request.
class StudentMarksDataSource {
  StudentMarksDataSource({
    required Future<String?> Function(String authUid) resolveStudentId,
    required Stream<StudentMarksResult> Function(String studentId) watchMarks,
  })  : _resolveStudentId = resolveStudentId,
        _watchMarks = watchMarks;

  final Future<String?> Function(String authUid) _resolveStudentId;
  final Stream<StudentMarksResult> Function(String studentId) _watchMarks;

  String? _authUid;
  Future<String?>? _identityFuture;
  final Map<String, Stream<StudentMarksResult>> _marksStreams = {};

  Future<String?> identityFor(String authUid) {
    if (_authUid != authUid) {
      _authUid = authUid;
      _identityFuture = null;
    }
    return _identityFuture ??= _resolveStudentId(authUid);
  }

  void retryIdentity(String authUid) {
    if (_authUid == authUid) _identityFuture = null;
  }

  Stream<StudentMarksResult> marksFor(String studentId) =>
      _marksStreams.putIfAbsent(studentId, () => _watchMarks(studentId));

  void retryMarks(String studentId) {
    _marksStreams.remove(studentId);
  }
}
