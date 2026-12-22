import 'package:flutter_test/flutter_test.dart';
import '../lib/data/models/attendance_record.dart';
import '../lib/data/models/attendance_section_report.dart';

AttendanceRecord sectionRecord(String student, String section, AttendanceStatus status) =>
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
  group('AttendanceSectionReport', () {
    test('groups sections and calculates rates independently', () {
      final reports = AttendanceSectionReport.groupBySection([
        sectionRecord('s1', 'B', AttendanceStatus.absent),
        sectionRecord('s2', 'A', AttendanceStatus.present),
        sectionRecord('s3', 'A', AttendanceStatus.late),
        sectionRecord('s4', 'A', AttendanceStatus.excused),
      ]);

      expect(reports.map((report) => report.section), ['A', 'B']);
      expect(reports.first.records, hasLength(3));
      expect(reports.first.summary.present, 1);
      expect(reports.first.summary.late, 1);
      expect(reports.first.summary.excused, 1);
      expect(reports.first.summary.eligible, 2);
      expect(reports.first.summary.percentage, 100);
      expect(reports.last.summary.absent, 1);
      expect(reports.last.summary.percentage, 0);
    });

    test('returns no sections for an empty report', () {
      expect(AttendanceSectionReport.groupBySection([]), isEmpty);
    });
  });
}
