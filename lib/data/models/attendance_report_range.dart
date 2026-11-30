class AttendanceReportRange {
  AttendanceReportRange({required this.period, required this.anchor});

  final String period;
  final DateTime anchor;

  DateTime get start {
    final day = DateTime(anchor.year, anchor.month, anchor.day);
    if (period == 'Weekly') return day.subtract(Duration(days: day.weekday - 1));
    if (period == 'Monthly') return DateTime(day.year, day.month);
    if (period == 'Yearly') return DateTime(day.year);
    return day;
  }

  DateTime get end {
    if (period == 'Weekly') return start.add(const Duration(days: 6));
    if (period == 'Monthly') return DateTime(start.year, start.month + 1, 0);
    if (period == 'Yearly') return DateTime(start.year, 12, 31);
    return start;
  }
}
