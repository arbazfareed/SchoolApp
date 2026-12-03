import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/data/models/attendance_report_summary.dart';
import 'package:school_system/data/models/student_data_model.dart';
import 'package:school_system/data/models/user_data_model.dart';
import 'package:school_system/presentation/viewmodels/auth_input_validator.dart';

void main() {
  group('Phase 2 workflow regression scenarios', () {
    test('admin-created student retains identity and enrollment display fields across edit', () {
      final student = StudentDataModel(uid: 'student-uid', fullName: 'Student One',
        email: 'student@school.test', rollNumber: '14', studentClass: 'Grade 8',
        section: 'A', attendancePercent: 0, createdAt: DateTime.utc(2026, 1, 1));
      final serialized = student.toFirestore();
      expect(serialized['class'], 'Grade 8');
      expect(serialized.containsKey('uid'), isFalse);
      final edited = student.copyWith(fullName: 'Student Updated', section: 'B');
      expect(edited.uid, student.uid);
      expect(edited.rollNumber, '14');
      expect(edited.studentClass, 'Grade 8');
      expect(edited.section, 'B');
      expect(edited.createdAt, student.createdAt);
    });

    test('role-based routing helpers recognize only expected role flags', () {
      final admin = UserDataModel(uid: 'a', fullName: 'Admin', email: 'a@school.test', role: 'ADMIN', createdAt: DateTime.utc(2026));
      final teacher = admin.copyWith(role: 'teacher');
      final student = admin.copyWith(role: 'student');
      expect(admin.isAdmin, isTrue); expect(admin.isTeacher, isFalse);
      expect(teacher.isTeacher, isTrue); expect(teacher.isAdmin, isFalse);
      expect(student.isStudent, isTrue); expect(student.isAdmin, isFalse);
      expect(AuthInputValidator.isAllowedSignupRole('admin'), isFalse);
    });

    test('teacher attendance scenario produces consistent report and stable record IDs', () {
      AttendanceRecord record(String student, AttendanceStatus status) => AttendanceRecord(
        studentId: student, courseId: 'course-1', className: 'Grade 8', section: 'A',
        dateKey: '2026-11-30', status: status, markedBy: 'teacher-uid',
        createdAt: DateTime.utc(2026,11,30), updatedAt: DateTime.utc(2026,11,30));
      final records = [record('s1', AttendanceStatus.present), record('s2', AttendanceStatus.absent),
        record('s3', AttendanceStatus.late), record('s4', AttendanceStatus.excused)];
      expect(records.map((r)=>r.id).toSet().length, 4);
      final summary = AttendanceReportSummary(records);
      expect(summary.total, 4); expect(summary.present, 1); expect(summary.absent, 1);
      expect(summary.late, 1); expect(summary.excused, 1);
      expect(summary.eligible, 3); expect(summary.attended, 2);
      expect(summary.percentage, closeTo(66.6667, 0.01));
      expect(records.every((r)=>r.markedBy=='teacher-uid'), isTrue);
    });

    test('empty attendance workflow has no percentage instead of divide-by-zero', () {
      expect(AttendanceReportSummary([]).percentage, isNull);
    });

    test('signup workflow rejects invalid email and privileged role', () {
      expect(AuthInputValidator.isValidEmail('student@school.test'), isTrue);
      expect(AuthInputValidator.isValidEmail('broken'), isFalse);
      expect(AuthInputValidator.isAllowedSignupRole('teacher'), isFalse);
      expect(AuthInputValidator.isAllowedSignupRole('admin'), isFalse);
    });
  });
}