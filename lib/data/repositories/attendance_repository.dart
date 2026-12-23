import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/attendance_record.dart';

/// Parsed result for an admin attendance report. Malformed records and every
/// member of a duplicate logical attendance key are excluded from totals.
class AttendanceRangeQueryResult {
  AttendanceRangeQueryResult({
    required Iterable<AttendanceRecord> records,
    required this.skippedInvalidRecords,
    this.skippedDuplicateRecords = 0,
    this.duplicateRecordGroups = 0,
  }) : records = List<AttendanceRecord>.unmodifiable(records) {
    if (skippedInvalidRecords < 0 ||
        skippedDuplicateRecords < 0 ||
        duplicateRecordGroups < 0) {
      throw ArgumentError('Attendance diagnostic counts cannot be negative.');
    }
  }

  factory AttendanceRangeQueryResult.fromDocumentData(
    Iterable<MapEntry<String, Map<String, dynamic>>> documents,
  ) {
    final validByLogicalKey = <String, List<AttendanceRecord>>{};
    var skippedInvalid = 0;
    for (final document in documents) {
      final record = AttendanceRecord.tryFromData(document.value);
      if (record == null) {
        skippedInvalid++;
      } else {
        validByLogicalKey.putIfAbsent(record.id, () => []).add(record);
      }
    }

    final records = <AttendanceRecord>[];
    var skippedDuplicates = 0;
    var duplicateGroups = 0;
    for (final group in validByLogicalKey.values) {
      if (group.length == 1) {
        records.add(group.single);
      } else {
        // Do not choose an arbitrary status when duplicate documents disagree.
        // Exclude the whole logical group and disclose it to the report UI.
        skippedDuplicates += group.length;
        duplicateGroups++;
      }
    }
    return AttendanceRangeQueryResult(
      records: records,
      skippedInvalidRecords: skippedInvalid,
      skippedDuplicateRecords: skippedDuplicates,
      duplicateRecordGroups: duplicateGroups,
    );
  }

  final List<AttendanceRecord> records;
  final int skippedInvalidRecords;
  final int skippedDuplicateRecords;
  final int duplicateRecordGroups;
}

class AttendanceRepository {
  AttendanceRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _records =>
      _db.collection('attendance_records');

  /// Resolves the school student document linked to this authenticated UID.
  /// The link document is readable only by its owner or an administrator.
  Future<String?> studentIdForAuthUid(String authUid) async {
    if (authUid.trim().isEmpty) {
      throw ArgumentError('Authenticated user ID is required.');
    }
    final link = await _db.collection('student_auth_links').doc(authUid).get();
    if (!link.exists) return null;
    final studentId = link.data()?['studentId'];
    return studentId is String && studentId.trim().isNotEmpty
        ? studentId.trim()
        : null;
  }

  List<AttendanceRecord> _parseRecords(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final validByLogicalKey = <String, List<AttendanceRecord>>{};
    final invalidIds = <String>[];
    for (final doc in docs) {
      final record = AttendanceRecord.tryFromFirestore(doc);
      if (record == null) {
        invalidIds.add(doc.id);
      } else {
        validByLogicalKey.putIfAbsent(record.id, () => []).add(record);
      }
    }
    final records = <AttendanceRecord>[];
    var duplicateGroups = 0;
    var skippedDuplicates = 0;
    for (final group in validByLogicalKey.values) {
      if (group.length == 1) {
        records.add(group.single);
      } else {
        duplicateGroups++;
        skippedDuplicates += group.length;
      }
    }
    if (invalidIds.isNotEmpty || duplicateGroups > 0) {
      debugPrint(
        'AttendanceRepository: skipped ${invalidIds.length} invalid and '
        '$skippedDuplicates duplicate attendance record(s) across '
        '$duplicateGroups duplicate group(s).',
      );
    }
    return records;
  }

  void _validateRecord(AttendanceRecord record) {
    if ([record.studentId, record.courseId, record.className, record.section, record.markedBy]
        .any((value) => value.trim().isEmpty)) {
      throw ArgumentError('Required attendance fields are missing.');
    }
    final datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    if (!datePattern.hasMatch(record.dateKey)) {
      throw ArgumentError('Date key must be YYYY-MM-DD.');
    }
    final parsedDate = DateTime.tryParse(record.dateKey);
    if (parsedDate == null ||
        AttendanceRecord.dateKeyFor(parsedDate) != record.dateKey) {
      throw ArgumentError('Date key must be a valid calendar date.');
    }
    if (record.note != null && record.note!.length > 500) {
      throw ArgumentError('Note is too long.');
    }
  }

  Future<void> save(AttendanceRecord record) async {
    _validateRecord(record);
    await _records.doc(record.id).set(record.toFirestore());
  }

  /// Atomically writes a roster, capped below Firestore's 500-write limit.
  Future<void> saveAll(List<AttendanceRecord> records) async {
    if (records.isEmpty) return;
    if (records.length > 450) {
      throw ArgumentError('Attendance roster is too large for a single atomic save.');
    }
    if (records.map((record) => record.id).toSet().length != records.length) {
      throw ArgumentError('Duplicate student attendance records in the roster.');
    }
    for (final record in records) {
      _validateRecord(record);
    }
    final batch = _db.batch();
    for (final record in records) {
      batch.set(_records.doc(record.id), record.toFirestore());
    }
    await batch.commit();
  }

  Future<AttendanceRecord?> get(
      String studentId, String courseId, String dateKey) async {
    final snapshot = await _records.doc('${studentId}_${courseId}_${dateKey}').get();
    if (!snapshot.exists) return null;
    return AttendanceRecord.tryFromFirestore(snapshot);
  }

  /// Loads all recorded attendance for one class on a calendar date.
  /// Course and section are intentionally not constrained, providing a
  /// complete class-wide daily summary.
  Future<List<AttendanceRecord>> classDateForClass(
    String className,
    String dateKey,
  ) async {
    final normalizedClass = className.trim();
    if (normalizedClass.isEmpty) {
      throw ArgumentError('Class is required.');
    }
    final parsedDate = DateTime.tryParse(dateKey);
    if (dateKey.length != 10 ||
        parsedDate == null ||
        AttendanceRecord.dateKeyFor(parsedDate) != dateKey) {
      throw ArgumentError('Date key must be a valid YYYY-MM-DD calendar date.');
    }
    final snapshot = await _records
        .where('class', isEqualTo: normalizedClass)
        .where('dateKey', isEqualTo: dateKey)
        .get();
    return _parseRecords(snapshot.docs);
  }

  Future<List<AttendanceRecord>> classDate(
      String courseId, String className, String section, String dateKey) async {
    final snapshot = await _records
        .where('courseId', isEqualTo: courseId)
        .where('class', isEqualTo: className)
        .where('section', isEqualTo: section)
        .where('dateKey', isEqualTo: dateKey)
        .get();
    return _parseRecords(snapshot.docs);
  }

  /// Loads all sections for one class in a bounded date range. The existing
  /// class/dateKey composite index supports this query; an optional course
  /// filter is applied to the bounded result set to avoid another index.
  Future<AttendanceRangeQueryResult> classRangeForClassWithDiagnostics({
    required String className,
    required DateTime start,
    required DateTime end,
    String? courseId,
  }) async {
    final normalizedClass = className.trim();
    if (normalizedClass.isEmpty) {
      throw ArgumentError('Class is required.');
    }
    final startKey = AttendanceRecord.dateKeyFor(start);
    final endKey = AttendanceRecord.dateKeyFor(end);
    if (startKey.compareTo(endKey) > 0) {
      throw ArgumentError('Start date cannot be after end date.');
    }
    final snapshot = await _records
        .where('class', isEqualTo: normalizedClass)
        .where('dateKey', isGreaterThanOrEqualTo: startKey)
        .where('dateKey', isLessThanOrEqualTo: endKey)
        .orderBy('dateKey')
        .get();
    final result = AttendanceRangeQueryResult.fromDocumentData(
      snapshot.docs.map((document) => MapEntry(document.id, document.data())),
    );
    final normalizedCourse = courseId?.trim();
    final filtered = normalizedCourse == null || normalizedCourse.isEmpty
        ? result.records
        : result.records
            .where((record) => record.courseId == normalizedCourse)
            .toList(growable: false);
    return AttendanceRangeQueryResult(
      records: filtered,
      skippedInvalidRecords: result.skippedInvalidRecords,
      skippedDuplicateRecords: result.skippedDuplicateRecords,
      duplicateRecordGroups: result.duplicateRecordGroups,
    );
  }

  /// Loads a class/section report and exposes malformed documents skipped
  /// during parsing so the admin report can disclose incomplete source data.
  Future<AttendanceRangeQueryResult> classRangeWithDiagnostics({
    required String className,
    required String section,
    required DateTime start,
    required DateTime end,
    String? courseId,
  }) async {
    final normalizedClass = className.trim();
    final normalizedSection = section.trim();
    if (normalizedClass.isEmpty || normalizedSection.isEmpty) {
      throw ArgumentError('Class and section are required.');
    }
    final startKey = AttendanceRecord.dateKeyFor(start);
    final endKey = AttendanceRecord.dateKeyFor(end);
    if (startKey.compareTo(endKey) > 0) {
      throw ArgumentError('Start date cannot be after end date.');
    }
    Query<Map<String, dynamic>> query = _records
        .where('class', isEqualTo: normalizedClass)
        .where('section', isEqualTo: normalizedSection)
        .where('dateKey', isGreaterThanOrEqualTo: startKey)
        .where('dateKey', isLessThanOrEqualTo: endKey);
    if (courseId != null && courseId.trim().isNotEmpty) {
      query = query.where('courseId', isEqualTo: courseId.trim());
    }
    final snapshot = await query.orderBy('dateKey').get();
    final result = AttendanceRangeQueryResult.fromDocumentData(
      snapshot.docs.map((document) => MapEntry(document.id, document.data())),
    );
    if (result.skippedInvalidRecords > 0 ||
        result.duplicateRecordGroups > 0) {
      debugPrint(
        'AttendanceRepository: skipped ${result.skippedInvalidRecords} invalid '
        'and ${result.skippedDuplicateRecords} duplicate attendance record(s) '
        'across ${result.duplicateRecordGroups} duplicate group(s) in the '
        'requested report range.',
      );
    }
    return result;
  }

  /// Backwards-compatible list API for existing attendance history callers.
  Future<List<AttendanceRecord>> classRange({
    required String className,
    required String section,
    required DateTime start,
    required DateTime end,
    String? courseId,
  }) async {
    final result = await classRangeWithDiagnostics(
      className: className,
      section: section,
      start: start,
      end: end,
      courseId: courseId,
    );
    return result.records;
  }

  /// Loads a student's attendance history, optionally constrained to an
  /// inclusive calendar-date range. Supplying only one boundary is invalid.
  Future<List<AttendanceRecord>> studentHistory(
    String studentId, {
    String? courseId,
    String? className,
    String? section,
    DateTime? start,
    DateTime? end,
  }) async {
    if (studentId.trim().isEmpty) {
      throw ArgumentError('Student ID is required.');
    }
    if ((start == null) != (end == null)) {
      throw ArgumentError('Both start and end dates are required for a range query.');
    }
    if ((className == null) != (section == null)) {
      throw ArgumentError('Class and section must be supplied together.');
    }
    if (start != null && end != null && start.isAfter(end)) {
      throw ArgumentError('Start date cannot be after end date.');
    }

    Query<Map<String, dynamic>> query =
        _records.where('studentId', isEqualTo: studentId.trim());
    if (courseId != null && courseId.trim().isNotEmpty) {
      query = query.where('courseId', isEqualTo: courseId.trim());
    }
    if (className != null && section != null) {
      if (className.trim().isEmpty || section.trim().isEmpty) {
        throw ArgumentError('Class and section cannot be empty.');
      }
      query = query
          .where('class', isEqualTo: className.trim())
          .where('section', isEqualTo: section.trim());
    }
    if (start != null && end != null) {
      query = query
          .where('dateKey',
              isGreaterThanOrEqualTo: AttendanceRecord.dateKeyFor(start))
          .where('dateKey',
              isLessThanOrEqualTo: AttendanceRecord.dateKeyFor(end));
    }
    final snapshot = await query.orderBy('dateKey', descending: true).get();
    return _parseRecords(snapshot.docs);
  }
}
