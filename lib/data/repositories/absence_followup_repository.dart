import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/attendance_record.dart';

class AbsenceFollowup {
  const AbsenceFollowup({
    required this.studentId,
    required this.className,
    required this.section,
    required this.dateKey,
    required this.reason,
    required this.calledAt,
    required this.calledBy,
    required this.createdAt,
    required this.updatedAt,
  });

  final String studentId;
  final String className;
  final String section;
  final String dateKey;
  final String reason;
  final DateTime calledAt;
  final String calledBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory AbsenceFollowup.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    if (data == null) {
      throw const FormatException('Absence follow-up record is empty.');
    }
    return AbsenceFollowup(
      studentId: data['studentId'] as String,
      className: data['class'] as String,
      section: data['section'] as String,
      dateKey: data['dateKey'] as String,
      reason: data['reason'] as String,
      calledAt: (data['calledAt'] as Timestamp).toDate(),
      calledBy: data['calledBy'] as String,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'studentId': studentId,
        'class': className,
        'section': section,
        'dateKey': dateKey,
        'called': true,
        'reason': reason,
        'calledAt': Timestamp.fromDate(calledAt),
        'calledBy': calledBy,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };
}

class AbsenceFollowupRepository {
  AbsenceFollowupRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  DocumentReference<Map<String, dynamic>> _reference(
    String studentId,
    String dateKey,
  ) =>
      _firestore.collection('absence_followups').doc('${studentId}_${dateKey}');

  Future<AbsenceFollowup?> get(String studentId, String dateKey) async {
    if (studentId.trim().isEmpty) {
      throw ArgumentError('Student ID is required.');
    }
    _validateDateKey(dateKey);
    final snapshot = await _reference(studentId, dateKey).get();
    return snapshot.exists ? AbsenceFollowup.fromFirestore(snapshot) : null;
  }

  /// Loads existing follow-ups for absent attendance rows using document-ID
  /// queries in batches, avoiding one network request per student/date pair.
  Future<List<AbsenceFollowup>> getForAttendanceRecords(
    Iterable<AttendanceRecord> records,
  ) async {
    final ids = records
        .where((record) => record.status == AttendanceStatus.absent)
        .map((record) => '${record.studentId}_${record.dateKey}')
        .toSet()
        .toList()
      ..sort();
    if (ids.isEmpty) return const [];

    final results = <AbsenceFollowup>[];
    for (var offset = 0; offset < ids.length; offset += 30) {
      final end = offset + 30 < ids.length ? offset + 30 : ids.length;
      final batch = ids.sublist(offset, end);
      final snapshot = await _firestore
          .collection('absence_followups')
          .where(FieldPath.documentId, whereIn: batch)
          .get();
      results.addAll(snapshot.docs.map(AbsenceFollowup.fromFirestore));
    }
    results.sort((a, b) {
      final date = a.dateKey.compareTo(b.dateKey);
      return date != 0 ? date : a.studentId.compareTo(b.studentId);
    });
    return results;
  }

  Future<void> save({
    required String studentId,
    required String className,
    required String section,
    required String dateKey,
    required String reason,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Please sign in again as an administrator.');
    if (studentId.trim().isEmpty ||
        className.trim().isEmpty ||
        section.trim().isEmpty) {
      throw ArgumentError('Student, class and section are required.');
    }
    final normalizedReason = reason.trim();
    if (normalizedReason.isEmpty || normalizedReason.length > 500) {
      throw ArgumentError('Enter a reason of 1 to 500 characters.');
    }
    _validateDateKey(dateKey);
    final reference = _reference(studentId, dateKey);
    final existing = await reference.get();
    final now = DateTime.now();
    final createdAt = existing.exists &&
            existing.data()?['createdAt'] is Timestamp
        ? (existing.data()!['createdAt'] as Timestamp).toDate()
        : now;
    final followup = AbsenceFollowup(
      studentId: studentId,
      className: className,
      section: section,
      dateKey: dateKey,
      reason: normalizedReason,
      calledAt: now,
      calledBy: uid,
      createdAt: createdAt,
      updatedAt: now,
    );
    await reference.set(followup.toFirestore());
  }

  void _validateDateKey(String dateKey) {
    final parsed = DateTime.tryParse(dateKey);
    if (dateKey.length != 10 ||
        parsed == null ||
        '${parsed.year.toString().padLeft(4, '0')}-'
                '${parsed.month.toString().padLeft(2, '0')}-'
                '${parsed.day.toString().padLeft(2, '0')}' !=
            dateKey) {
      throw ArgumentError('Date must be a valid YYYY-MM-DD calendar date.');
    }
  }
}
