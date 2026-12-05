import 'package:school_system/data/models/attendance_record.dart';

class StudentAttendanceGroupStats {
  final String name;
  final int registeredStudents;
  final int expectedStudents;
  final int pendingStudents;
  final int expectedEntries;
  final int recordedEntries;
  final int present;
  final int absent;
  final int late;
  final int excused;

  const StudentAttendanceGroupStats({
    required this.name,
    required this.registeredStudents,
    required this.expectedStudents,
    required this.pendingStudents,
    required this.expectedEntries,
    required this.recordedEntries,
    required this.present,
    required this.absent,
    required this.late,
    required this.excused,
  });

  int get pendingEntries => (expectedEntries - recordedEntries).clamp(0, expectedEntries).toInt();
  int get eligibleEntries => present + absent + late;
  double? get attendanceRate =>
      eligibleEntries == 0 ? null : (present + late) * 100 / eligibleEntries;
  double? get completionRate =>
      expectedEntries == 0 ? null : recordedEntries * 100 / expectedEntries;
  bool get hasPendingAttendance => pendingEntries > 0;
}

class StudentAttendanceClassStats extends StudentAttendanceGroupStats {
  final Map<String, StudentAttendanceGroupStats> sections;

  const StudentAttendanceClassStats({
    required super.name,
    required super.registeredStudents,
    required super.expectedStudents,
    required super.pendingStudents,
    required super.expectedEntries,
    required super.recordedEntries,
    required super.present,
    required super.absent,
    required super.late,
    required super.excused,
    required this.sections,
  });
}

/// Date-specific school-wide statistics. Attendance is measured against active
/// enrollment rows (one expected mark per student/course/class/section).
/// This avoids treating students without an active course enrollment as absent.
class AdminStudentAttendanceStatistics {
  final int totalStudents;
  final int enrolledStudents;
  final int pendingStudents;
  final int expectedEntries;
  final int recordedEntries;
  final int present;
  final int absent;
  final int late;
  final int excused;
  final Map<String, StudentAttendanceClassStats> classes;

  const AdminStudentAttendanceStatistics({
    required this.totalStudents,
    required this.enrolledStudents,
    required this.pendingStudents,
    required this.expectedEntries,
    required this.recordedEntries,
    required this.present,
    required this.absent,
    required this.late,
    required this.excused,
    required this.classes,
  });

  int get pendingEntries => (expectedEntries - recordedEntries).clamp(0, expectedEntries).toInt();
  int get eligibleEntries => present + absent + late;
  double? get attendanceRate =>
      eligibleEntries == 0 ? null : (present + late) * 100 / eligibleEntries;
  double? get completionRate =>
      expectedEntries == 0 ? null : recordedEntries * 100 / expectedEntries;

  static AdminStudentAttendanceStatistics build({
    required Iterable<Map<String, dynamic>> students,
    required Map<String, List<String>> activeClasses,
    required Iterable<Map<String, dynamic>> activeEnrollments,
    required Iterable<Map<String, dynamic>> attendanceDocuments,
  }) {
    final studentIdsByGroup = <String, Set<String>>{};
    final allStudentIds = <String>{};
    final studentIdsByClass = <String, Set<String>>{};
    final classNames = <String>{...activeClasses.keys};

    for (final student in students) {
      final id = (student['id'] ?? '').toString().trim();
      if (id.isEmpty) continue;
      allStudentIds.add(id);
      final className = (student['class'] ?? '').toString().trim();
      final rawSection = (student['section'] ?? '').toString().trim();
      final section = rawSection.isEmpty ? 'Other / unconfigured' : rawSection;
      if (className.isEmpty) continue;
      classNames.add(className);
      studentIdsByClass.putIfAbsent(className, () => <String>{}).add(id);
      if (section.isNotEmpty) {
        studentIdsByGroup.putIfAbsent(_groupKey(className, section), () => <String>{}).add(id);
      }
    }

    final enrollmentByKey = <String, Map<String, String>>{};
    final expectedStudentIds = <String>{};
    final pendingStudentIds = <String>{};
    final expectedByGroup = <String, int>{};
    final enrollmentStudentsByGroup = <String, Set<String>>{};
    final enrollmentKeysByGroup = <String, List<String>>{};

    for (final enrollment in activeEnrollments) {
      if (enrollment['active'] != true) continue;
      final studentId = (enrollment['studentId'] ?? '').toString().trim();
      final courseId = (enrollment['courseId'] ?? '').toString().trim();
      final className = (enrollment['class'] ?? '').toString().trim();
      final section = (enrollment['section'] ?? '').toString().trim();
      if (studentId.isEmpty || courseId.isEmpty || className.isEmpty || section.isEmpty) continue;
      classNames.add(className);
      final key = _attendanceKey(studentId, courseId, className, section);
      enrollmentByKey[key] = {
        'studentId': studentId,
        'class': className,
        'section': section,
      };
    }

    for (final entry in enrollmentByKey.entries) {
      final row = entry.value;
      final className = row['class']!;
      final section = row['section']!;
      final studentId = row['studentId']!;
      final group = _groupKey(className, section);
      expectedStudentIds.add(studentId);
      expectedByGroup[group] = (expectedByGroup[group] ?? 0) + 1;
      enrollmentStudentsByGroup.putIfAbsent(group, () => <String>{}).add(studentId);
      enrollmentKeysByGroup.putIfAbsent(group, () => <String>[]).add(entry.key);
    }

    final attendanceByKey = <String, AttendanceStatus>{};
    for (final data in attendanceDocuments) {
      final record = AttendanceRecord.tryFromData(data);
      if (record == null) continue;
      final key = _attendanceKey(record.studentId, record.courseId, record.className, record.section);
      if (enrollmentByKey.containsKey(key)) attendanceByKey[key] = record.status;
    }

    final statusByGroup = <String, Map<AttendanceStatus, int>>{};
    final pendingByGroup = <String, Set<String>>{};
    var totalPresent = 0;
    var totalAbsent = 0;
    var totalLate = 0;
    var totalExcused = 0;
    var totalRecorded = 0;

    for (final entry in enrollmentByKey.entries) {
      final group = _groupKey(entry.value['class']!, entry.value['section']!);
      final status = attendanceByKey[entry.key];
      if (status == null) {
        pendingStudentIds.add(entry.value['studentId']!);
        pendingByGroup.putIfAbsent(group, () => <String>{}).add(entry.value['studentId']!);
        continue;
      }
      totalRecorded++;
      final counts = statusByGroup.putIfAbsent(group, () => <AttendanceStatus, int>{});
      counts[status] = (counts[status] ?? 0) + 1;
      switch (status) {
        case AttendanceStatus.present:
          totalPresent++;
          break;
        case AttendanceStatus.absent:
          totalAbsent++;
          break;
        case AttendanceStatus.late:
          totalLate++;
          break;
        case AttendanceStatus.excused:
          totalExcused++;
          break;
      }
    }

    final allGroups = <String>{...studentIdsByGroup.keys, ...expectedByGroup.keys};
    for (final entry in activeClasses.entries) {
      for (final section in entry.value) {
        allGroups.add(_groupKey(entry.key, section));
      }
    }

    final sectionsByClass = <String, Map<String, StudentAttendanceGroupStats>>{};
    for (final group in allGroups) {
      final parts = _splitGroupKey(group);
      final className = parts.$1;
      final section = parts.$2;
      final statuses = statusByGroup[group] ?? const <AttendanceStatus, int>{};
      final expectedKeys = enrollmentKeysByGroup[group] ?? const <String>[];
      final recorded = expectedKeys.where(attendanceByKey.containsKey).length;
      final expectedStudentsInGroup = enrollmentStudentsByGroup[group] ?? const <String>{};
      final registeredStudents = studentIdsByGroup[group] ?? const <String>{};
      sectionsByClass.putIfAbsent(className, () => {})[section] = StudentAttendanceGroupStats(
        name: section,
        registeredStudents: registeredStudents.length,
        expectedStudents: expectedStudentsInGroup.length,
        pendingStudents: (pendingByGroup[group] ?? const <String>{}).length,
        expectedEntries: expectedKeys.length,
        recordedEntries: recorded,
        present: statuses[AttendanceStatus.present] ?? 0,
        absent: statuses[AttendanceStatus.absent] ?? 0,
        late: statuses[AttendanceStatus.late] ?? 0,
        excused: statuses[AttendanceStatus.excused] ?? 0,
      );
    }

    final classStats = <String, StudentAttendanceClassStats>{};
    for (final className in classNames) {
      final sectionStats = sectionsByClass[className] ?? <String, StudentAttendanceGroupStats>{};
      final rows = sectionStats.values;
      int sum(int Function(StudentAttendanceGroupStats) value) =>
          rows.fold<int>(0, (total, row) => total + value(row));
      final expectedStudentsForClass = <String>{};
      for (final group in enrollmentStudentsByGroup.entries) {
        if (_splitGroupKey(group.key).$1 == className) expectedStudentsForClass.addAll(group.value);
      }
      final pendingForClass = <String>{};
      for (final group in pendingByGroup.entries) {
        if (_splitGroupKey(group.key).$1 == className) pendingForClass.addAll(group.value);
      }
      classStats[className] = StudentAttendanceClassStats(
        name: className,
        registeredStudents: (studentIdsByClass[className] ?? const <String>{}).length,
        expectedStudents: expectedStudentsForClass.length,
        pendingStudents: pendingForClass.length,
        expectedEntries: sum((row) => row.expectedEntries),
        recordedEntries: sum((row) => row.recordedEntries),
        present: sum((row) => row.present),
        absent: sum((row) => row.absent),
        late: sum((row) => row.late),
        excused: sum((row) => row.excused),
        sections: Map<String, StudentAttendanceGroupStats>.unmodifiable(sectionStats),
      );
    }

    return AdminStudentAttendanceStatistics(
      totalStudents: allStudentIds.length,
      enrolledStudents: expectedStudentIds.length,
      pendingStudents: pendingStudentIds.length,
      expectedEntries: enrollmentByKey.length,
      recordedEntries: totalRecorded,
      present: totalPresent,
      absent: totalAbsent,
      late: totalLate,
      excused: totalExcused,
      classes: Map<String, StudentAttendanceClassStats>.unmodifiable(classStats),
    );
  }

  static String _groupKey(String className, String section) => '$className\u001f$section';
  static String _attendanceKey(String studentId, String courseId, String className, String section) =>
      '$studentId\u001f$courseId\u001f$className\u001f$section';
  static (String, String) _splitGroupKey(String key) {
    final index = key.indexOf('\u001f');
    return (key.substring(0, index), key.substring(index + 1));
  }
}
