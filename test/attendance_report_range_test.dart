import 'package:flutter_test/flutter_test.dart';
import '../lib/data/models/attendance_report_range.dart';

void main() {
  group('AttendanceReportRange', () {
    test('daily includes only selected calendar date', () {
      final range = AttendanceReportRange(period: 'Daily', anchor: DateTime(2026, 11, 30, 15));
      expect(range.start, DateTime(2026, 11, 30));
      expect(range.end, DateTime(2026, 11, 30));
    });
    test('weekly starts Monday and ends Sunday', () {
      final range = AttendanceReportRange(period: 'Weekly', anchor: DateTime(2026, 11, 30));
      expect(range.start, DateTime(2026, 11, 30));
      expect(range.end, DateTime(2026, 12, 6));
    });
    test('weekly anchor Sunday still covers prior Monday through Sunday', () {
      final range = AttendanceReportRange(period: 'Weekly', anchor: DateTime(2026, 12, 6));
      expect(range.start, DateTime(2026, 11, 30));
      expect(range.end, DateTime(2026, 12, 6));
    });
    test('monthly handles leap year', () {
      final range = AttendanceReportRange(period: 'Monthly', anchor: DateTime(2028, 2, 17));
      expect(range.start, DateTime(2028, 2, 1));
      expect(range.end, DateTime(2028, 2, 29));
    });
    test('yearly range includes December 31', () {
      final range = AttendanceReportRange(period: 'Yearly', anchor: DateTime(2026, 7, 9));
      expect(range.start, DateTime(2026, 1, 1));
      expect(range.end, DateTime(2026, 12, 31));
    });
  });
}
