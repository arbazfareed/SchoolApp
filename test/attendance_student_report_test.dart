import 'package:flutter_test/flutter_test.dart';
import '../lib/data/models/attendance_record.dart';
import '../lib/data/models/attendance_student_report.dart';

AttendanceRecord attendance(String student, String course, AttendanceStatus status) => AttendanceRecord(
  studentId: student, courseId: course, className: 'Grade 8', section: 'A',
  dateKey: '2026-12-01', status: status, markedBy: 'teacher-1',
  createdAt: DateTime(2026, 12, 1), updatedAt: DateTime(2026, 12, 1));

void main() {
  group('AttendanceStudentReport', () {
    test('groups records from multiple courses by student', () {
      final reports = AttendanceStudentReport.groupByStudent([
        attendance('student-b', 'old-course', AttendanceStatus.absent),
        attendance('student-a', 'old-course', AttendanceStatus.present),
        attendance('student-a', 'completed-course', AttendanceStatus.late),
        attendance('student-a', 'current-course', AttendanceStatus.excused),
      ]);
      expect(reports.map((r) => r.studentId), ['student-a', 'student-b']);
      final first = reports.first;
      expect(first.records.length, 3);
      expect(first.summary.present, 1);
      expect(first.summary.late, 1);
      expect(first.summary.excused, 1);
      expect(first.summary.eligible, 2);
      expect(first.summary.percentage, 100);
      expect(reports.last.summary.percentage, 0);
    });
    test('uses the student name and falls back safely for missing profiles', () {
      expect(attendanceStudentDisplayName('student-a', {'student-a': 'Ayesha Khan'}), 'Ayesha Khan');
      expect(attendanceStudentDisplayName('deleted-student', const {}), 'Student record unavailable');
      expect(attendanceStudentDisplayName('blank-name', {'blank-name': '  '}), 'Student record unavailable');
    });
    test('empty input returns no student summaries', () {
      expect(AttendanceStudentReport.groupByStudent([]), isEmpty);
    });
  });
}
