import 'package:flutter_test/flutter_test.dart';
import '../lib/data/models/attendance_record.dart';

void main() {
  group('AttendanceRecord date key', () {
    test('pads month and day', () => expect(AttendanceRecord.dateKeyFor(DateTime(2026, 2, 3)), '2026-02-03'));
    test('formats year boundary dates', () {
      expect(AttendanceRecord.dateKeyFor(DateTime(2026, 12, 31)), '2026-12-31');
      expect(AttendanceRecord.dateKeyFor(DateTime(2027, 1, 1)), '2027-01-01');
    });
    test('uses calendar date values without time components', () => expect(AttendanceRecord.dateKeyFor(DateTime(2026, 9, 8, 23, 59)), '2026-09-08'));
  });
}
