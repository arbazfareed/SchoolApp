import 'package:flutter_test/flutter_test.dart';
import '../lib/data/models/attendance_record.dart';
import '../lib/data/utils/attendance_section_summary_csv.dart';

AttendanceRecord sectionRecord(
  String student,
  String section,
  AttendanceStatus status,
) =>
    AttendanceRecord(
      studentId: student,
      courseId: 'course-1',
      className: 'Grade 8',
      section: section,
      dateKey: '2026-12-03',
      status: status,
      markedBy: 'teacher-1',
      createdAt: DateTime(2026, 12, 3),
      updatedAt: DateTime(2026, 12, 3),
    );

void main() {
  group('encodeSectionAttendanceSummaryCsv', () {
    test('exports alphabetically ordered section totals and rates', () {
      final csv = encodeSectionAttendanceSummaryCsv([
        sectionRecord('s1', 'B', AttendanceStatus.absent),
        sectionRecord('s2', 'A', AttendanceStatus.present),
        sectionRecord('s3', 'A', AttendanceStatus.late),
        sectionRecord('s4', 'A', AttendanceStatus.excused),
      ]);

      final rows = csv.split('\r\n');
      expect(rows, hasLength(3));
      expect(rows[0], contains('"Section","Attendance Entries"'));
      expect(
        rows[1],
        contains('"A","3","1","1","0","1","2","2","100.0%"'),
      );
      expect(
        rows[2],
        contains('"B","1","0","0","1","0","1","0","0.0%"'),
      );
    });

    test('exports header only when there are no records', () {
      final csv = encodeSectionAttendanceSummaryCsv([]);
      expect(csv.split('\r\n'), hasLength(1));
      expect(csv, contains('"Attendance Rate"'));
    });
  });
}
