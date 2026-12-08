import 'package:flutter/material.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/data/repositories/attendance_repository.dart';
import 'package:school_system/data/utils/csv_encoder.dart';
import 'package:school_system/data/utils/csv_exporter.dart';

typedef TeacherClassAttendanceReportLoader = Future<List<AttendanceRecord>> Function({
  required String className,
  required String section,
  required DateTime start,
  required DateTime end,
  required String courseId,
});

class TeacherClassAttendanceReportScreen extends StatefulWidget {
  final Map<String, dynamic> classData;
  final TeacherClassAttendanceReportLoader? reportLoader;

  const TeacherClassAttendanceReportScreen({
    super.key,
    required this.classData,
    this.reportLoader,
  });

  @override
  State<TeacherClassAttendanceReportScreen> createState() =>
      _TeacherClassAttendanceReportScreenState();
}

class _TeacherClassAttendanceReportScreenState
    extends State<TeacherClassAttendanceReportScreen> {
  late DateTime _start;
  late DateTime _end;
  List<AttendanceRecord> _records = const [];
  bool _loading = true;
  String? _error;
  int _requestRevision = 0;

  String get _courseId => (widget.classData['courseId'] ?? '').toString().trim();
  String get _className =>
      (widget.classData['class'] ?? widget.classData['className'] ?? '')
          .toString()
          .trim();
  String get _section => (widget.classData['section'] ?? '').toString().trim();

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _end = DateTime(today.year, today.month, today.day);
    _start = _end.subtract(const Duration(days: 29));
    _loadReport();
  }

  @override
  void didUpdateWidget(covariant TeacherClassAttendanceReportScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_identity(oldWidget.classData) != _identity(widget.classData) ||
        oldWidget.reportLoader != widget.reportLoader) {
      _loadReport();
    }
  }

  String _identity(Map<String, dynamic> data) =>
      '${data['courseId'] ?? ''}|${data['class'] ?? data['className'] ?? ''}|${data['section'] ?? ''}';

  Future<void> _loadReport() async {
    final revision = ++_requestRevision;
    final courseId = _courseId;
    final className = _className;
    final section = _section;
    final start = _start;
    final end = _end;
    setState(() {
      _loading = true;
      _error = null;
      _records = const [];
    });
    if ([courseId, className, section].any((value) => value.isEmpty)) {
      if (!mounted || revision != _requestRevision) return;
      setState(() {
        _loading = false;
        _error = 'Assigned class details are missing. The report cannot be loaded.';
      });
      return;
    }
    try {
      final loader = widget.reportLoader;
      final records = loader != null
          ? await loader(
              className: className,
              section: section,
              start: start,
              end: end,
              courseId: courseId,
            )
          : await AttendanceRepository().classRange(
              className: className,
              section: section,
              start: start,
              end: end,
              courseId: courseId,
            );
      if (!mounted || revision != _requestRevision) return;
      final sorted = [...records]
        ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
      setState(() {
        _records = sorted;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || revision != _requestRevision) return;
      setState(() {
        _loading = false;
        _error = 'Class attendance could not be loaded. Check your connection and assignment, then retry.';
      });
    }
  }

  Future<void> _chooseDate({required bool isStart}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: isStart ? _start : _end,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (selected == null || !mounted) return;
    final normalized = DateTime(selected.year, selected.month, selected.day);
    final nextStart = isStart ? normalized : _start;
    final nextEnd = isStart ? _end : normalized;
    if (nextStart.isAfter(nextEnd)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Start date cannot be after end date.')),
      );
      return;
    }
    setState(() {
      _start = nextStart;
      _end = nextEnd;
    });
    await _loadReport();
  }

  int _count(AttendanceStatus status) =>
      _records.where((record) => record.status == status).length;

  List<_StudentAttendanceSummary> get _studentSummaries {
    final grouped = <String, List<AttendanceRecord>>{};
    for (final record in _records) {
      grouped.putIfAbsent(record.studentId, () => <AttendanceRecord>[]).add(record);
    }
    final summaries = grouped.entries
        .map((entry) => _StudentAttendanceSummary(entry.key, entry.value))
        .toList()
      ..sort((a, b) => a.studentId.compareTo(b.studentId));
    return summaries;
  }

  String _dateLabel(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  String get _csv => encodeCsvRows([
        ['Student ID', 'Course ID', 'Class', 'Section', 'Date', 'Status', 'Marked By', 'Note'],
        ..._records.map((record) => [
              record.studentId,
              record.courseId,
              record.className,
              record.section,
              record.dateKey,
              record.status.name,
              record.markedBy,
              record.note,
            ]),
      ]);

  Future<void> _shareCsv() async {
    try {
      await shareCsvFile(
        csv: _csv,
        fileName: 'class_attendance_${_start.year}${_start.month.toString().padLeft(2, '0')}${_start.day.toString().padLeft(2, '0')}_${_end.year}${_end.month.toString().padLeft(2, '0')}${_end.day.toString().padLeft(2, '0')}.csv',
        subject: 'Class attendance report • $_className $_section',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export CSV: $error')),
      );
    }
  }

  @override
  void dispose() {
    _requestRevision++;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('Attendance Report • $_className $_section'),
        actions: [
          IconButton(
            tooltip: 'Export CSV',
            onPressed: _loading || _records.isEmpty ? null : _shareCsv,
            icon: const Icon(Icons.share),
          ),
          IconButton(
            tooltip: 'Refresh report',
            onPressed: _loading ? null : _loadReport,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _loading ? null : () => _chooseDate(isStart: true),
                    icon: const Icon(Icons.calendar_today),
                    label: Text('From: ${_dateLabel(_start)}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _loading ? null : () => _chooseDate(isStart: false),
                    icon: const Icon(Icons.event),
                    label: Text('To: ${_dateLabel(_end)}'),
                  ),
                ),
              ],
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.cloud_off_outlined, size: 42),
                              const SizedBox(height: 12),
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _loadReport,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _records.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'No attendance records were found for this class and date range.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            children: [
                              Text(
                                '${_records.length} attendance record(s)',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _summaryChip('Present', _count(AttendanceStatus.present), theme),
                                  _summaryChip('Absent', _count(AttendanceStatus.absent), theme),
                                  _summaryChip('Late', _count(AttendanceStatus.late), theme),
                                  _summaryChip('Excused', _count(AttendanceStatus.excused), theme),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Text(
                                'Student attendance summary',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              ..._studentSummaries.map((summary) => Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    child: ListTile(
                                      title: Text(summary.studentId),
                                      subtitle: Text(
                                        'Present: ${summary.present} • Late: ${summary.late} • Absent: ${summary.absent} • Excused: ${summary.excused}',
                                      ),
                                      trailing: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            summary.eligibleDays == 0
                                                ? '—'
                                                : '${summary.attendanceRate.toStringAsFixed(1)}%',
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(fontWeight: FontWeight.bold),
                                          ),
                                          const Text('attendance', style: TextStyle(fontSize: 10)),
                                        ],
                                      ),
                                    ),
                                  )),
                              const SizedBox(height: 16),
                              Text(
                                'Attendance records',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              ..._records.map((record) => Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        child: Icon(_statusIcon(record.status)),
                                      ),
                                      title: Text('Student ID: ${record.studentId}'),
                                      subtitle: Text(
                                        '${_dateLabel(DateTime.parse(record.dateKey))}'
                                        '${record.note == null || record.note!.trim().isEmpty ? '' : '\n${record.note}'}',
                                      ),
                                      trailing: Text(
                                        record.status.name.toUpperCase(),
                                        style: theme.textTheme.labelMedium?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: record.status == AttendanceStatus.absent
                                              ? theme.colorScheme.error
                                              : theme.colorScheme.primary,
                                        ),
                                      ),
                                    ),
                                  )),
                            ],
                          ),
          ),
        ],
      ),
    );
  }

  Widget _summaryChip(String label, int count, ThemeData theme) => Chip(
        label: Text('$label: $count'),
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
      );

  IconData _statusIcon(AttendanceStatus status) {
    switch (status) {
      case AttendanceStatus.present:
        return Icons.check_circle_outline;
      case AttendanceStatus.absent:
        return Icons.cancel_outlined;
      case AttendanceStatus.late:
        return Icons.schedule;
      case AttendanceStatus.excused:
        return Icons.event_busy_outlined;
    }
  }

class _StudentAttendanceSummary {
  final String studentId;
  final List<AttendanceRecord> records;

  const _StudentAttendanceSummary(this.studentId, this.records);

  int _count(AttendanceStatus status) =>
      records.where((record) => record.status == status).length;

  int get present => _count(AttendanceStatus.present);
  int get late => _count(AttendanceStatus.late);
  int get absent => _count(AttendanceStatus.absent);
  int get excused => _count(AttendanceStatus.excused);
  int get attendedDays => present + late;
  int get eligibleDays => attendedDays + absent;
  double get attendanceRate =>
      eligibleDays == 0 ? 0 : attendedDays * 100 / eligibleDays;
}
}
