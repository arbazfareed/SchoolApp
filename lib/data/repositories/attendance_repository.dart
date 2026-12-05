import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/attendance_record.dart';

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
    final records = <AttendanceRecord>[];
    final invalidIds = <String>[];
    for (final doc in docs) {
      final record = AttendanceRecord.tryFromFirestore(doc);
      if (record == null) {
        invalidIds.add(doc.id);
      } else {
        records.add(record);
      }
    }
    if (invalidIds.isNotEmpty) {
      debugPrint(
        'AttendanceRepository: skipped ${invalidIds.length} invalid '
        'attendance record(s): ${invalidIds.join(', ')}',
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
  /// Section and course are intentionally not constrained so the admin
  /// dashboard can show a complete class-wide daily summary.
  /// Loads all recorded attendance for one class on a calendar date.
  /// Section and course are intentionally not constrained so the admin
  /// dashboard can show a complete class-wide daily summary.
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
    String courseId,
    String className,
    String section,
    String dateKey,
  ) async {
    final snapshot = await _records
        .where('courseId', isEqualTo: courseId)
        .where('class', isEqualTo: className)
        .where('section', isEqualTo: section)
        .where('dateKey', isEqualTo: dateKey)
        .get();
    return _parseRecords(snapshot.docs);
  }

  Future<List<AttendanceRecord>> classRange({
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
    return _parseRecords(snapshot.docs);
  }

  /// Loads a student's attendance history, optionally constrained to an
  /// inclusive calendar-date range. Supplying only one boundary is invalid.
  Future<List<AttendanceRecord>> studentHistory(
    String studentId, {
    String? courseId,
    DateTime? start,
    DateTime? end,
  }) async {
    if (studentId.trim().isEmpty) {
      throw ArgumentError('Student ID is required.');
    }
    if ((start == null) != (end == null)) {
      throw ArgumentError('Both start and end dates are required for a range query.');
    }
    if (start != null && end != null && start.isAfter(end)) {
      throw ArgumentError('Start date cannot be after end date.');
    }

    Query<Map<String, dynamic>> query =
        _records.where('studentId', isEqualTo: studentId.trim());
    if (courseId != null && courseId.trim().isNotEmpty) {
      query = query.where('courseId', isEqualTo: courseId.trim());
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
).hasMatch(dateKey)) {
      throw ArgumentError('Date key must be YYYY-MM-DD.');
    }
    final parsedDate = DateTime.tryParse(dateKey);
    if (parsedDate == null || AttendanceRecord.dateKeyFor(parsedDate) != dateKey) {
      throw ArgumentError('Date key must be a valid calendar date.');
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

  Future<List<AttendanceRecord>> classRange({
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
    return _parseRecords(snapshot.docs);
  }

  /// Loads a student's attendance history, optionally constrained to an
  /// inclusive calendar-date range. Supplying only one boundary is invalid.
  Future<List<AttendanceRecord>> studentHistory(
    String studentId, {
    String? courseId,
    DateTime? start,
    DateTime? end,
  }) async {
    if (studentId.trim().isEmpty) {
      throw ArgumentError('Student ID is required.');
    }
    if ((start == null) != (end == null)) {
      throw ArgumentError('Both start and end dates are required for a range query.');
    }
    if (start != null && end != null && start.isAfter(end)) {
      throw ArgumentError('Start date cannot be after end date.');
    }

    Query<Map<String, dynamic>> query =
        _records.where('studentId', isEqualTo: studentId.trim());
    if (courseId != null && courseId.trim().isNotEmpty) {
      query = query.where('courseId', isEqualTo: courseId.trim());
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
