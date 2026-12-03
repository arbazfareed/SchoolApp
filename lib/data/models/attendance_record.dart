import 'package:cloud_firestore/cloud_firestore.dart';

enum AttendanceStatus { present, absent, late, excused }

class AttendanceRecord {
  final String studentId;
  final String courseId;
  final String className;
  final String section;
  final String dateKey;
  final String markedBy;
  final AttendanceStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? note;

  const AttendanceRecord({
    required this.studentId,
    required this.courseId,
    required this.className,
    required this.section,
    required this.dateKey,
    required this.status,
    required this.markedBy,
    required this.createdAt,
    required this.updatedAt,
    this.note,
  });

  String get id => '${studentId}_${courseId}_${dateKey}';

  Map<String, dynamic> toFirestore() => {
        'studentId': studentId,
        'courseId': courseId,
        'class': className,
        'section': section,
        'dateKey': dateKey,
        'status': status.name,
        'markedBy': markedBy,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
        'note': note,
      };

  /// Strict parser for callers that need to know when a stored record is bad.
  /// Throws [FormatException] with the invalid field instead of leaking casts.
  factory AttendanceRecord.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final record = data == null ? null : tryFromData(data);
    if (record == null) {
      throw FormatException(
        'Attendance record "${doc.id}" has missing or invalid fields.',
      );
    }
    return record;
  }

  /// Tolerant parser used by repository list reads. Invalid legacy/corrupt
  /// documents are skipped so one bad document cannot break an entire report.
  static AttendanceRecord? tryFromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return data == null ? null : tryFromData(data);
  }

  /// Parses Firestore and legacy-compatible timestamp representations.
  /// Required identifiers/status/date remain strict; absent or malformed
  /// timestamps and malformed optional notes invalidate this record.
  static AttendanceRecord? tryFromData(Map<String, dynamic> data) {
    String? requiredString(String key) {
      final value = data[key];
      if (value is! String || value.trim().isEmpty) return null;
      return value;
    }

    DateTime? readDateTime(Object? value) {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String) return DateTime.tryParse(value);
      return null;
    }

    final studentId = requiredString('studentId');
    final courseId = requiredString('courseId');
    final className = requiredString('class');
    final section = requiredString('section');
    final dateKey = requiredString('dateKey');
    final markedBy = requiredString('markedBy');
    final rawStatus = requiredString('status');
    final createdAt = readDateTime(data['createdAt']);
    final updatedAt = readDateTime(data['updatedAt']);
    final rawNote = data['note'];

    if (studentId == null ||
        courseId == null ||
        className == null ||
        section == null ||
        dateKey == null ||
        markedBy == null ||
        rawStatus == null ||
        createdAt == null ||
        updatedAt == null ||
        (rawNote != null && rawNote is! String)) {
      return null;
    }

    final datePattern = RegExp(r'^\\d{4}-\\d{2}-\\d{2}$');
    final parsedDate = datePattern.hasMatch(dateKey)
        ? DateTime.tryParse(dateKey)
        : null;
    if (parsedDate == null || dateKeyFor(parsedDate) != dateKey) {
      return null;
    }

    AttendanceStatus? status;
    for (final candidate in AttendanceStatus.values) {
      if (candidate.name == rawStatus) {
        status = candidate;
        break;
      }
    }
    if (status == null) return null;

    return AttendanceRecord(
      studentId: studentId,
      courseId: courseId,
      className: className,
      section: section,
      dateKey: dateKey,
      status: status,
      markedBy: markedBy,
      createdAt: createdAt,
      updatedAt: updatedAt,
      note: rawNote as String?,
    );
  }

  static String dateKeyFor(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
