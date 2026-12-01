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
      expect(s.percentage, closeTo(66.6667, 0.01)); expect(s.excused, 1);
    });
    test('only excused records return null rate', () {
      final s = AttendanceReportSummary([record(AttendanceStatus.excused), record(AttendanceStatus.excused)]);
      expect(s.total, 2); expect(s.eligible, 0); expect(s.percentage, isNull);
    });
    test('empty report returns null rate and zero counts', () {
      final s = AttendanceReportSummary([]);
      expect(s.total, 0); expect(s.present, 0); expect(s.absent, 0);
      expect(s.late, 0); expect(s.excused, 0); expect(s.percentage, isNull);
    });
    test('all absences produce zero rate', () {
      final s = AttendanceReportSummary([record(AttendanceStatus.absent), record(AttendanceStatus.absent)]);
      expect(s.percentage, 0); expect(s.attended, 0);
    });
    test('all present records produce full rate', () {
      final s = AttendanceReportSummary([record(AttendanceStatus.present), record(AttendanceStatus.present)]);
      expect(s.percentage, 100); expect(s.attended, 2);
    });
    test('mixed records calculate rate based on present and late', () {
      final s = AttendanceReportSummary([record(AttendanceStatus.present), record(AttendanceStatus.late), record(AttendanceStatus.absent), record(AttendanceStatus.excused)]);
      expect(s.percentage, closeTo(66.6667, 0.01));
    });
  });
}
