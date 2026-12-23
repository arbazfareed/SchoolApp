class AttendanceReportRange {
  AttendanceReportRange({
    required this.period,
    required this.anchor,
    this.customStart,
    this.customEnd,
  }) {
    if (period == 'Custom') {
      if (customStart == null || customEnd == null) {
        throw ArgumentError('Custom reports require both start and end dates.');
      }
      if (_dateOnly(customStart!).isAfter(_dateOnly(customEnd!))) {
        throw ArgumentError('Custom report start date cannot be after end date.');
      }
    }
  }

  final DateTime? customStart;
  final DateTime? customEnd;

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  final String period;
  final DateTime anchor;

  DateTime get start {\n    if (period == 'Custom') return _dateOnly(customStart!);
    final day = DateTime(anchor.year, anchor.month, anchor.day);
    if (period == 'Weekly') return day.subtract(Duration(days: day.weekday - 1));
    if (period == 'Monthly') return DateTime(day.year, day.month);
    if (period == 'Yearly') return DateTime(day.year);
    return day;
  }

  DateTime get end {\n    if (period == 'Custom') return _dateOnly(customEnd!);
    if (period == 'Weekly') return start.add(const Duration(days: 6));
    if (period == 'Monthly') return DateTime(start.year, start.month + 1, 0);
    if (period == 'Yearly') return DateTime(start.year, 12, 31);
    return start;
  }
}
