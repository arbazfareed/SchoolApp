import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/attendance_record.dart';

class AttendanceRepository {
  AttendanceRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _records =>
      _db.collection('attendance_records');

  /// Writes a complete class roster's attendance in one atomic Firestore batch.
  /// The batch is capped below Firestore's 500-write limit to leave room for future writes.
  Future<void> saveAll(List<AttendanceRecord> records) async {
    if (records.isEmpty) return;
    if (records.length > 450) {
      throw ArgumentError('Attendance roster is too large for a single atomic save.');
    }
    final ids = records.map((record) => record.id).toSet();
    if (ids.length != records.length) {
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

  void _validateRecord(AttendanceRecord record) {
    if ([record.studentId, record.courseId, record.className, record.section, record.markedBy]
        .any((value) => value.trim().isEmpty)) {
      throw ArgumentError('Required attendance fields are missing.');
    }
    final datePattern = RegExp(r'^\\d{4}-\\d{2}-\\d{2}
    if ([record.studentId, record.courseId, record.className, record.section, record.markedBy]
        .any((value) => value.trim().isEmpty)) {
      throw ArgumentError('Required attendance fields are missing.');
    }
    final datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    if (!datePattern.hasMatch(record.dateKey)) {
      throw ArgumentError('Date key must be YYYY-MM-DD.');
    }
    final parsedDate = DateTime.tryParse(record.dateKey);
    if (parsedDate == null || AttendanceRecord.dateKeyFor(parsedDate) != record.dateKey) {
      throw ArgumentError('Date key must be a valid calendar date.');
    }
    if (record.note != null && record.note!.length > 500) {
      throw ArgumentError('Note is too long.');
    }
    await _records.doc(record.id).set(record.toFirestore());
  }

  Future<AttendanceRecord?> get(String studentId, String courseId, String dateKey) async {
    final snapshot = await _records.doc('${studentId}_${courseId}_${dateKey}').get();
    return snapshot.exists ? AttendanceRecord.fromFirestore(snapshot) : null;
  }

  Future<List<AttendanceRecord>> classDate(
      String courseId, String className, String section, String dateKey) async {
    final snapshot = await _records
        .where('courseId', isEqualTo: courseId)
        .where('class', isEqualTo: className)
        .where('section', isEqualTo: section)
        .where('dateKey', isEqualTo: dateKey)
        .get();
    return snapshot.docs.map(AttendanceRecord.fromFirestore).toList();
  }

  Future<List<AttendanceRecord>> classRange({
    required String className,
    required String section,
    required DateTime start,
    required DateTime end,
    String? courseId,
  }) async {
    Query<Map<String, dynamic>> query = _records
        .where('class', isEqualTo: className)
        .where('section', isEqualTo: section)
        .where('dateKey', isGreaterThanOrEqualTo: AttendanceRecord.dateKeyFor(start))
        .where('dateKey', isLessThanOrEqualTo: AttendanceRecord.dateKeyFor(end));
    if (courseId != null && courseId.trim().isNotEmpty) {
      query = query.where('courseId', isEqualTo: courseId.trim());
    }
    final snapshot = await query.orderBy('dateKey').get();
    return snapshot.docs.map(AttendanceRecord.fromFirestore).toList();
  }

  Future<List<AttendanceRecord>> studentHistory(String studentId, {String? courseId}) async {
    Query<Map<String, dynamic>> query = _records.where('studentId', isEqualTo: studentId);
    if (courseId != null && courseId.trim().isNotEmpty) {
      query = query.where('courseId', isEqualTo: courseId.trim());
    }
    final snapshot = await query.orderBy('dateKey', descending: true).get();
    return snapshot.docs.map(AttendanceRecord.fromFirestore).toList();
  }
}
);
    if (!datePattern.hasMatch(record.dateKey)) throw ArgumentError('Date key must be YYYY-MM-DD.');
    final parsedDate = DateTime.tryParse(record.dateKey);
    if (parsedDate == null || AttendanceRecord.dateKeyFor(parsedDate) != record.dateKey) {
      throw ArgumentError('Date key must be a valid calendar date.');
    }
    if (record.note != null && record.note!.length > 500) throw ArgumentError('Note is too long.');
  }

  Future<void> save(AttendanceRecord record) async {
    if ([record.studentId, record.courseId, record.className, record.section, record.markedBy]
        .any((value) => value.trim().isEmpty)) {
      throw ArgumentError('Required attendance fields are missing.');
    }
    final datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    if (!datePattern.hasMatch(record.dateKey)) {
      throw ArgumentError('Date key must be YYYY-MM-DD.');
    }
    final parsedDate = DateTime.tryParse(record.dateKey);
    if (parsedDate == null || AttendanceRecord.dateKeyFor(parsedDate) != record.dateKey) {
      throw ArgumentError('Date key must be a valid calendar date.');
    }
    if (record.note != null && record.note!.length > 500) {
      throw ArgumentError('Note is too long.');
    }
    await _records.doc(record.id).set(record.toFirestore());
  }

  Future<AttendanceRecord?> get(String studentId, String courseId, String dateKey) async {
    final snapshot = await _records.doc('${studentId}_${courseId}_${dateKey}').get();
    return snapshot.exists ? AttendanceRecord.fromFirestore(snapshot) : null;
  }

  Future<List<AttendanceRecord>> classDate(
      String courseId, String className, String section, String dateKey) async {
    final snapshot = await _records
        .where('courseId', isEqualTo: courseId)
        .where('class', isEqualTo: className)
        .where('section', isEqualTo: section)
        .where('dateKey', isEqualTo: dateKey)
        .get();
    return snapshot.docs.map(AttendanceRecord.fromFirestore).toList();
  }

  Future<List<AttendanceRecord>> classRange({
    required String className,
    required String section,
    required DateTime start,
    required DateTime end,
    String? courseId,
  }) async {
    Query<Map<String, dynamic>> query = _records
        .where('class', isEqualTo: className)
        .where('section', isEqualTo: section)
        .where('dateKey', isGreaterThanOrEqualTo: AttendanceRecord.dateKeyFor(start))
        .where('dateKey', isLessThanOrEqualTo: AttendanceRecord.dateKeyFor(end));
    if (courseId != null && courseId.trim().isNotEmpty) {
      query = query.where('courseId', isEqualTo: courseId.trim());
    }
    final snapshot = await query.orderBy('dateKey').get();
    return snapshot.docs.map(AttendanceRecord.fromFirestore).toList();
  }

  Future<List<AttendanceRecord>> studentHistory(String studentId, {String? courseId}) async {
    Query<Map<String, dynamic>> query = _records.where('studentId', isEqualTo: studentId);
    if (courseId != null && courseId.trim().isNotEmpty) {
      query = query.where('courseId', isEqualTo: courseId.trim());
    }
    final snapshot = await query.orderBy('dateKey', descending: true).get();
    return snapshot.docs.map(AttendanceRecord.fromFirestore).toList();
  }
}
