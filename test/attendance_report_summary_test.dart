import 'package:flutter_test/flutter_test.dart';
import '../lib/data/models/attendance_record.dart';
import '../lib/data/models/attendance_report_summary.dart';

AttendanceRecord record(AttendanceStatus status) => AttendanceRecord(
  studentId: 's1', courseId: 'c1', className: 'Grade 9', section: 'A',
  dateKey: '2026-11-30', status: status, markedBy: 'admin',
  createdAt: DateTime(2026, 11, 30), updatedAt: DateTime(2026, 11, 30));

void main() {
  group('AttendanceReportSummary', () {
    test('excludes excused entries from denominator and attended count', () {
      final s = AttendanceReportSummary([record(AttendanceStatus.present), record(AttendanceStatus.late), record(AttendanceStatus.absent), record(AttendanceStatus.excused)]);
      expect(s.total, 4); expect(s.eligible, 3); expect(s.attended, 2);
      expect(s.percentage, closeTo(66.6667, 0.01));
      expect(s.excused, 1);
    });
    test('returns null percentage when records are only excused', () {
      final s = AttendanceReportSummary([record(AttendanceStatus.excused)]);
      expect(s.total, 1); expect(s.eligible, 0); expect(s.percentage, isNull);
    });
    test('empty report returns null percentage', () {
      expect(AttendanceReportSummary([]).percentage, isNull);
    });
    test('all absences produce zero rate', () {
      final s = AttendanceReportSummary([record(AttendanceStatus.absent), record(AttendanceStatus.absent)]);
      expect(s.percentage, 0); expect(s.attended, 0);
    });
  });
}
