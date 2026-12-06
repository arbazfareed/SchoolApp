import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/class_schedule.dart';

/// Persists weekly periods and enforces collision rules inside a transaction.
class ClassScheduleRepository {
  ClassScheduleRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _schedules =>
      _db.collection('class_schedules');

  Stream<List<ClassSchedule>> watchSchedules() => _schedules.snapshots().map(
        (snapshot) => snapshot.docs
            .map((doc) => ClassSchedule.fromMap(doc.id, doc.data()))
            .where((period) => period.active)
            .toList()
          ..sort((a, b) {
            final day = a.dayOfWeek.compareTo(b.dayOfWeek);
            if (day != 0) return day;
            final time = a.startMinute.compareTo(b.startMinute);
            if (time != 0) return time;
            final cls = a.className.compareTo(b.className);
            return cls != 0 ? cls : a.section.compareTo(b.section);
          }),
      );

  /// Teachers can only request periods assigned to their authenticated UID.
  /// Firestore Rules enforce the same teacherId constraint server-side.
  Stream<List<ClassSchedule>> watchTeacherSchedules(String teacherId) {
    final normalizedId = teacherId.trim();
    if (normalizedId.isEmpty) {
      return Stream.error(ArgumentError('A teacher account is required.'));
    }
    return _schedules
        .where('teacherId', isEqualTo: normalizedId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ClassSchedule.fromMap(doc.id, doc.data()))
            .where((period) => period.active)
            .toList()
          ..sort(_comparePeriods));
  }

  /// Resolves the authenticated student's school record and streams only
  /// periods for that record's class and section. Rules enforce this scope too.
  Stream<List<ClassSchedule>> watchStudentSchedules(String authUid) async* {
    final normalizedUid = authUid.trim();
    if (normalizedUid.isEmpty) {
      throw ArgumentError('A student account is required.');
    }
    final link = await _db.collection('student_auth_links').doc(normalizedUid).get();
    final studentId = link.data()?['studentId'];
    if (!link.exists || studentId is! String || studentId.trim().isEmpty) {
      throw StateError('Your school student record is not linked to this login. Please contact the school administrator.');
    }
    final student = await _db.collection('students').doc(studentId.trim()).get();
    if (!student.exists) {
      throw StateError('Your linked school student record could not be found. Please contact the school administrator.');
    }
    final data = student.data()!;
    final className = data['class'];
    final section = data['section'];
    if (className is! String || className.trim().isEmpty ||
        section is! String || section.trim().isEmpty) {
      throw StateError('Your school record is missing its class or section. Please contact the school administrator.');
    }
    yield* _schedules
        .where('class', isEqualTo: className.trim())
        .where('section', isEqualTo: section.trim())
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ClassSchedule.fromMap(doc.id, doc.data()))
            .where((period) => period.active)
            .toList()
          ..sort(_comparePeriods));
  }

  static int _comparePeriods(ClassSchedule a, ClassSchedule b) {
    final day = a.dayOfWeek.compareTo(b.dayOfWeek);
    if (day != 0) return day;
    final time = a.startMinute.compareTo(b.startMinute);
    if (time != 0) return time;
    final cls = a.className.compareTo(b.className);
    return cls != 0 ? cls : a.section.compareTo(b.section);
  }

  Future<String> save(ClassSchedule period) async {
    validate(period);
    final ref = period.id.isEmpty ? _schedules.doc() : _schedules.doc(period.id);
    final dayLock = _db.collection('class_schedule_day_locks')
        .doc('weekday_${period.dayOfWeek}');
    await _db.runTransaction((transaction) async {
      // Every schedule write for a weekday updates the same lock document.
      // A concurrent writer invalidates this transaction and causes its
      // callback (including the fresh query below) to run again.
      final lockSnapshot = await transaction.get(dayLock);
      final assignmentRef = _db.collection('course_assignments').doc(
        '${period.courseId}_${period.className}_${period.section}',
      );
      final assignmentSnapshot = await transaction.get(assignmentRef);
      final courseSnapshot = await transaction.get(
        _db.collection('courses').doc(period.courseId),
      );
      final classSnapshot = await transaction.get(
        _db.collection('school_classes').doc(period.className),
      );
      final assignment = assignmentSnapshot.data();
      if (!assignmentSnapshot.exists ||
          assignment?['active'] != true ||
          assignment?['teacherId'] != period.teacherId ||
          assignment?['courseId'] != period.courseId ||
          assignment?['class'] != period.className ||
          assignment?['section'] != period.section) {
        throw StateError(
          'The selected teacher is not actively assigned to this course, class and section. Update Teacher Assignments first.',
        );
      }
      if (!courseSnapshot.exists || courseSnapshot.data()?['active'] != true) {
        throw StateError(
          'The selected course is inactive or unavailable. Activate the course before scheduling periods.',
        );
      }
      final classData = classSnapshot.data();
      final registeredSections = classData?['sections'];
      if (!classSnapshot.exists ||
          classData?['active'] != true ||
          registeredSections is! List ||
          !registeredSections.contains(period.section)) {
        throw StateError(
          'The selected class or section is inactive or no longer registered. Update Class & Section Registry first.',
        );
      }
      final existingSnapshot = await _schedules
          .where('dayOfWeek', isEqualTo: period.dayOfWeek)
          .get();
      final existing = existingSnapshot.docs
          .where((doc) => doc.id != ref.id && doc.data()['active'] == true)
          .map((doc) => ClassSchedule.fromMap(doc.id, doc.data()));
      final conflict = findConflict(period, existing);
      if (conflict != null) throw StateError(conflict);
      final revision = (lockSnapshot.data()?['revision'] as int?) ?? 0;
      transaction.set(dayLock, {'revision': revision + 1});
      transaction.set(ref, period.toMap());
    });
    return ref.id;
  }

  Future<void> deactivate(String id) =>
      _schedules.doc(id).update({'active': false});

  static void validate(ClassSchedule period) {
    if (period.dayOfWeek < DateTime.monday ||
        period.dayOfWeek > DateTime.sunday) {
      throw ArgumentError('Choose a valid day of the week.');
    }
    if ([period.className, period.section, period.courseId, period.teacherId]
        .any((value) => value.trim().isEmpty)) {
      throw ArgumentError('Class, section, course and teacher are required.');
    }
    if (period.startMinute < 0 ||
        period.endMinute > 1440 ||
        period.startMinute >= period.endMinute) {
      throw ArgumentError('End time must be later than start time.');
    }
    if (period.room.trim().length > 40) {
      throw ArgumentError('Room name must be 40 characters or fewer.');
    }
  }

  /// Half-open intervals mean adjacent periods (09:00–09:40, 09:40–10:20)
  /// do not overlap.
  static String? findConflict(
    ClassSchedule candidate,
    Iterable<ClassSchedule> existing,
  ) {
    for (final other in existing) {
      if (!other.active || other.dayOfWeek != candidate.dayOfWeek) continue;
      final overlaps = candidate.startMinute < other.endMinute &&
          other.startMinute < candidate.endMinute;
      if (!overlaps) continue;
      if (candidate.className.trim() == other.className.trim() &&
          candidate.section.trim() == other.section.trim()) {
        return 'This class and section already has a period at ${other.timeLabel}.';
      }
      if (candidate.teacherId.trim() == other.teacherId.trim()) {
        return 'This teacher is already assigned to ${other.className} '
            '${other.section} at ${other.timeLabel}.';
      }
      if (candidate.room.trim().isNotEmpty &&
          candidate.room.trim().toLowerCase() == other.room.trim().toLowerCase()) {
        return 'Room ${candidate.room.trim()} is already booked at ${other.timeLabel}.';
      }
    }
    return null;
  }
}
