import 'package:flutter_test/flutter_test.dart';
import '../lib/data/models/attendance_record.dart';
import '../lib/data/utils/attendance_student_summary_csv.dart';

AttendanceRecord record(
  String studentId,
  String courseId,
  AttendanceStatus status, {
  String section = 'A',
}) =>
    AttendanceRecord(
      studentId: studentId,
      courseId: courseId,
      className: 'Grade 8',
      section: section,
      dateKey: '2026-12-01',
      status: status,
      markedBy: 'teacher-1',
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
    );

void main() {
  group('encodeStudentAttendanceSummaryCsv', () {
    test('exports one reconciled row per student across courses', () {
      final csv = encodeStudentAttendanceSummaryCsv(
        [
          record('student-b', 'course-1', AttendanceStatus.absent),
          record('student-a', 'course-1', AttendanceStatus.present),
          record('student-a', 'course-2', AttendanceStatus.late, section: 'B'),
          record('student-a', 'course-3', AttendanceStatus.excused),
        ],
        studentNames: {'student-a': 'Ayesha Khan'},
      );

      final rows = csv.split('\r\n');
      expect(rows, hasLength(3));
      expect(rows.first, contains('"Student Name","Student ID"'));
      expect(rows[1], contains('"Ayesha Khan","student-a","Grade 8","A, B"'));
      expect(rows[1], contains('"3","1","1","0","1","2","2","100.0%"'));
      expect(rows[2], contains('"Student record unavailable","student-b"'));
      expect(rows[2], contains('"1","0","0","1","0","1","0","0.0%"'));
    });

    test('exports empty report with headers only', () {
      final csv = encodeStudentAttendanceSummaryCsv([]);
      expect(csv.split('\r\n'), hasLength(1));
      expect(csv, contains('"Attendance Rate"'));
    });

    test('protects untrusted student names through shared CSV encoder', () {
      final csv = encodeStudentAttendanceSummaryCsv(
        [record('student-a', 'course-1', AttendanceStatus.present)],
        studentNames: {'student-a': '=HYPERLINK("https://evil.example","open")'},
      );
      expect(csv, contains('"\'=HYPERLINK(""https://evil.example"",""open"")"'));
    });
  });
}
