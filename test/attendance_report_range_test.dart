import 'package:flutter_test/flutter_test.dart';
import '../lib/data/models/attendance_report_range.dart';

void main() {
  group('AttendanceReportRange', () {
    test('daily includes only selected calendar date and strips time', () {
      final range = AttendanceReportRange(period: 'Daily', anchor: DateTime(2026, 11, 30, 15, 42));
      expect(range.start, DateTime(2026, 11, 30));
      expect(range.end, DateTime(2026, 11, 30));
    });
    test('weekly starts Monday and ends Sunday across month boundary', () {
      final range = AttendanceReportRange(period: 'Weekly', anchor: DateTime(2026, 11, 30));
      expect(range.start, DateTime(2026, 11, 30));
      expect(range.end, DateTime(2026, 12, 6));
    });
    test('weekly anchor Sunday still covers prior Monday through Sunday', () {
      final range = AttendanceReportRange(period: 'Weekly', anchor: DateTime(2026, 12, 6));
      expect(range.start, DateTime(2026, 11, 30));
      expect(range.end, DateTime(2026, 12, 6));
    });
    test('weekly anchor Monday in January handles previous-year days', () {
      final range = AttendanceReportRange(period: 'Weekly', anchor: DateTime(2027, 1, 4));
      expect(range.start, DateTime(2027, 1, 4));
      expect(range.end, DateTime(2027, 1, 10));
    });
    test('monthly handles leap year February', () {
      final range = AttendanceReportRange(period: 'Monthly', anchor: DateTime(2028, 2, 17));
      expect(range.start, DateTime(2028, 2, 1));
      expect(range.end, DateTime(2028, 2, 29));
    });
    test('monthly handles December year rollover', () {
      final range = AttendanceReportRange(period: 'Monthly', anchor: DateTime(2026, 12, 31));
      expect(range.start, DateTime(2026, 12, 1));
      expect(range.end, DateTime(2026, 12, 31));
    });
    test('custom range preserves inclusive calendar boundaries and strips time', () {
      final range = AttendanceReportRange(
        period: 'Custom',
        anchor: DateTime(2026, 12, 23),
        customStart: DateTime(2026, 11, 12, 18, 30),
        customEnd: DateTime(2026, 12, 3, 9, 15),
      );
      expect(range.start, DateTime(2026, 11, 12));
      expect(range.end, DateTime(2026, 12, 3));
    });

    test('custom range rejects a missing boundary', () {
      expect(
        () => AttendanceReportRange(
          period: 'Custom',
          anchor: DateTime(2026, 12, 23),
        ),
        throwsArgumentError,
      );
    });

    test('custom range rejects start after end', () {
      expect(
        () => AttendanceReportRange(
          period: 'Custom',
          anchor: DateTime(2026, 12, 23),
          customStart: DateTime(2026, 12, 4),
          customEnd: DateTime(2026, 12, 3),
        ),
        throwsArgumentError,
      );
    });

    test('yearly range includes both calendar boundaries', () {
      final range = AttendanceReportRange(period: 'Yearly', anchor: DateTime(2026, 7, 9));
      expect(range.start, DateTime(2026, 1, 1));
      expect(range.end, DateTime(2026, 12, 31));
    });
  });
}
