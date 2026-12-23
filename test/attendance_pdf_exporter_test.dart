import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/data/models/student_data_model.dart';
import 'package:school_system/data/repositories/absence_followup_repository.dart';
import 'package:school_system/data/utils/attendance_pdf_exporter.dart';

void main() {
  final now = DateTime.utc(2026, 12, 1);
  final records = [
    AttendanceRecord(
      studentId: 'student-1',
      courseId: 'math',
      className: 'Grade 5',
      section: 'A',
      dateKey: '2026-12-02',
      status: AttendanceStatus.absent,
      markedBy: 'teacher-1',
      createdAt: now,
      updatedAt: now,
      note: 'Family reported illness',
    ),
    AttendanceRecord(
      studentId: 'student-1',
      courseId: 'math',
      className: 'Grade 5',
      section: 'A',
      dateKey: '2026-12-01',
      status: AttendanceStatus.present,
      markedBy: 'teacher-1',
      createdAt: now,
      updatedAt: now,
    ),
  ];
  final student = StudentDataModel(
    uid: 'student-1',
    fullName: 'Ayesha Khan',
    email: '',
    rollNumber: '105',
    studentClass: 'Grade 5',
    section: 'A',
    attendancePercent: 50,
    additionalData: {
      'fatherName': 'Ahmed Khan',
      'phone': '+923001234567',
    },
    createdAt: now,
  );
  final followup = AbsenceFollowup(
    studentId: 'student-1',
    className: 'Grade 5',
    section: 'A',
    dateKey: '2026-12-02',
    reason: 'Student was unwell.',
    calledAt: now,
    calledBy: 'admin-1',
    createdAt: now,
    updatedAt: now,
  );

  test('builds a valid individual student PDF', () async {
    final bytes = await AttendancePdfExporter.buildStudentReport(
      records: records,
      student: student,
      studentId: student.uid,
      studentName: student.fullName,
      followups: [followup],
      reportScope: 'Grade 5 / A • 2026-12-01 — 2026-12-02',
    );

    expect(bytes, isNotEmpty);
    expect(utf8.decode(bytes.take(5).toList()), '%PDF-');
  });

  test('builds a valid consolidated PDF for all students', () async {
    final bytes = await AttendancePdfExporter.buildOverallReport(
      records: records,
      studentProfiles: {student.uid: student},
      studentNames: {student.uid: student.fullName},
      followups: [followup],
      reportScope: 'Grade 5 / A',
    );

    expect(bytes, isNotEmpty);
    expect(utf8.decode(bytes.take(5).toList()), '%PDF-');
  });

  test('builds a valid PDF when profile and follow-up data are unavailable',
      () async {
    final bytes = await AttendancePdfExporter.buildStudentReport(
      records: records,
      student: null,
      studentId: 'deleted-student',
      studentName: 'Student record unavailable',
      followups: const <AbsenceFollowup>[],
      reportScope: 'Historical report',
    );

    expect(bytes, isNotEmpty);
    expect(utf8.decode(bytes.take(5).toList()), '%PDF-');
  });
}
