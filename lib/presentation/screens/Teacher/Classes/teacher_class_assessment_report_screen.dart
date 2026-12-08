import 'package:flutter/material.dart';
import 'package:school_system/data/models/mark_record.dart';
import 'package:school_system/data/repositories/marks_repository.dart';
import 'package:school_system/data/utils/csv_encoder.dart';
import 'package:school_system/data/utils/csv_exporter.dart';

typedef TeacherClassAssessmentReportLoader = Future<List<MarkRecord>> Function({
  required String courseId,
  required String className,
  required String section,
  required DateTime start,
  required DateTime end,
});

class TeacherClassAssessmentReportScreen extends StatefulWidget {
  final Map<String, dynamic> classData;
  final TeacherClassAssessmentReportLoader? reportLoader;

  const TeacherClassAssessmentReportScreen({
    super.key,
    required this.classData,
    this.reportLoader,
  });

  @override
  State<TeacherClassAssessmentReportScreen> createState() =>
      _TeacherClassAssessmentReportScreenState();
}

class _TeacherClassAssessmentReportScreenState
    extends State<TeacherClassAssessmentReportScreen> {
  late DateTime _start;
  late DateTime _end;
  List<MarkRecord> _records = const [];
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

  String _identity(Map<String, dynamic> data) =>
      '${data['courseId'] ?? ''}|${data['class'] ?? data['className'] ?? ''}|${data['section'] ?? ''}';

  @override
  void didUpdateWidget(covariant TeacherClassAssessmentReportScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_identity(oldWidget.classData) != _identity(widget.classData) ||
        oldWidget.reportLoader != widget.reportLoader) {
      _loadReport();
    }
  }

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
              courseId: courseId,
              className: className,
              section: section,
              start: start,
              end: end,
            )
          : await MarksRepository().classRange(
              courseId: courseId,
              className: className,
              section: section,
              start: start,
              end: end,
            );
      if (!mounted || revision != _requestRevision) return;
      final sorted = [...records]..sort((a, b) => b.date.compareTo(a.date));
      setState(() {
        _records = sorted;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || revision != _requestRevision) return;
      setState(() {
        _loading = false;
        _error = 'Class assessment results could not be loaded. Check your connection and assignment, then retry.';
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

  String _dateLabel(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  Map<String, List<MarkRecord>> get _assessments {
    final grouped = <String, List<MarkRecord>>{};
    for (final record in _records) {
      final key = record.assessmentId;
      grouped.putIfAbsent(key, () => <MarkRecord>[]).add(record);
    }
    return grouped;
  }

  double get _overallAverage => _records.isEmpty
      ? 0
      : _records.fold<double>(0, (sum, record) => sum + record.percentage) /
          _records.length;

  List<_StudentAssessmentSummary> get _studentSummaries {
    final grouped = <String, List<MarkRecord>>{};
    for (final record in _records) {
      grouped.putIfAbsent(record.studentId, () => <MarkRecord>[]).add(record);
    }
    final summaries = grouped.entries
        .map((entry) => _StudentAssessmentSummary(entry.key, entry.value))
        .toList()
      ..sort((a, b) => a.studentId.compareTo(b.studentId));
    return summaries;
  }

  String get _csv => encodeCsvRows([
        ['Assessment ID', 'Assessment Title', 'Assessment Type', 'Date', 'Student ID', 'Score', 'Maximum Score', 'Percentage'],
        ..._records.map((record) => [
              record.assessmentId,
              record.assessmentTitle,
              record.assessmentType,
              _dateLabel(record.date),
              record.studentId,
              record.score,
              record.maxScore,
              record.percentage.toStringAsFixed(2),
            ]),
      ]);

  Future<void> _shareCsv() async {
    try {
      await shareCsvFile(
        csv: _csv,
        fileName: 'class_assessments_${_start.year}${_start.month.toString().padLeft(2, '0')}${_start.day.toString().padLeft(2, '0')}_${_end.year}${_end.month.toString().padLeft(2, '0')}${_end.day.toString().padLeft(2, '0')}.csv',
        subject: 'Class assessment report • $_className $_section',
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
    final assessments = _assessments.entries.toList()
      ..sort((a, b) => b.value.first.date.compareTo(a.value.first.date));
    return Scaffold(
      appBar: AppBar(
        title: Text('Assessment Report • $_className $_section'),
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
                                'No assessment results were found for this class and date range.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            children: [
                              Text(
                                '${assessments.length} assessment(s) • ${_records.length} student result(s)',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text('Class average'),
                                      Text(
                                        '${_overallAverage.toStringAsFixed(1)}%',
                                        style: theme.textTheme.titleLarge?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Student performance summary',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ..._studentSummaries.map((summary) => Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    child: ListTile(
                                      title: Text(summary.studentId),
                                      subtitle: Text(
                                        '${summary.resultCount} assessment result(s)',
                                      ),
                                      trailing: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            '${summary.averagePercentage.toStringAsFixed(1)}%',
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(fontWeight: FontWeight.bold),
                                          ),
                                          const Text(
                                            'average result',
                                            style: TextStyle(fontSize: 10),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )),
                              const SizedBox(height: 8),
                              ...assessments.map((entry) {
                                final records = entry.value;
                                final average = records.fold<double>(
                                      0,
                                      (sum, record) => sum + record.percentage,
                                    ) /
                                    records.length;
                                final first = records.first;
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  child: ExpansionTile(
                                    key: PageStorageKey<String>(entry.key),
                                    title: Text(first.assessmentTitle),
                                    subtitle: Text(
                                      '${first.assessmentType} • ${_dateLabel(first.date)} • ${records.length} student(s)',
                                    ),
                                    trailing: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          '${average.toStringAsFixed(1)}%',
                                          style: theme.textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const Text('average', style: TextStyle(fontSize: 10)),
                                      ],
                                    ),
                                    children: records.map((record) {
                                      return ListTile(
                                        dense: true,
                                        title: Text('Student ID: ${record.studentId}'),
                                        subtitle: Text(
                                          '${record.score.toStringAsFixed(2)} / ${record.maxScore.toStringAsFixed(2)}',
                                        ),
                                        trailing: Text(
                                          '${record.percentage.toStringAsFixed(1)}%',
                                          style: theme.textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                );
                              }),
                            ],
                          ),
          ),
        ],
      ),
    );
  }
}

class _StudentAssessmentSummary {
  final String studentId;
  final List<MarkRecord> records;

  const _StudentAssessmentSummary(this.studentId, this.records);

  int get resultCount => records.length;

  double get averagePercentage => records.fold<double>(
        0,
        (sum, record) => sum + record.percentage,
      ) / records.length;
}
