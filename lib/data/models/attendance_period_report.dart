import 'attendance_record.dart';
import 'attendance_report_summary.dart';

/// Attendance totals grouped into calendar weeks or months.
class AttendancePeriodReport {
  factory AttendancePeriodReport({
    required DateTime start,
    required DateTime end,
    required Iterable<AttendanceRecord> records,
  }) {
    final snapshot = List<AttendanceRecord>.of(records);
    return AttendancePeriodReport._(start, end, snapshot);
  }

  AttendancePeriodReport._(
    this.start,
    this.end,
    List<AttendanceRecord> records,
  )   : records = List<AttendanceRecord>.unmodifiable(records),
        summary = AttendanceReportSummary(records);

  final DateTime start;
  final DateTime end;
  final List<AttendanceRecord> records;
  final AttendanceReportSummary summary;

  String get label =>
      '${AttendanceRecord.dateKeyFor(start)} — ${AttendanceRecord.dateKeyFor(end)}';

  static DateTime _recordDate(AttendanceRecord record) {
    final parsed = DateTime.parse(record.dateKey);
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  static List<AttendancePeriodReport> _group(
    Iterable<AttendanceRecord> records,
    DateTime Function(DateTime) startFor,
    DateTime Function(DateTime) endFor,
  ) {
    final grouped = <DateTime, List<AttendanceRecord>>{};
    for (final record in records) {
      final date = _recordDate(record);
      final start = startFor(date);
      grouped.putIfAbsent(start, () => []).add(record);
    }
    final starts = grouped.keys.toList()..sort();
    return starts
        .map((start) => AttendancePeriodReport(
              start: start,
              end: endFor(start),
              records: grouped[start]!,
            ))
        .toList(growable: false);
  }

  /// Groups records into Monday–Sunday calendar weeks.
  static List<AttendancePeriodReport> groupByWeek(
    Iterable<AttendanceRecord> records,
  ) =>
      _group(
        records,
        (date) => date.subtract(Duration(days: date.weekday - 1)),
        (start) => start.add(const Duration(days: 6)),
      );

  /// Groups records into calendar months, including leap-year February.
  static List<AttendancePeriodReport> groupByMonth(
    Iterable<AttendanceRecord> records,
  ) =>
      _group(
        records,
        (date) => DateTime(date.year, date.month),
        (start) => DateTime(start.year, start.month + 1, 0),
      );
}
