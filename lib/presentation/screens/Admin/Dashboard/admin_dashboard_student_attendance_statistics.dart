import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/data/repositories/class_registry_repository.dart';
import 'admin_student_attendance_statistics_model.dart';

abstract class AdminStudentAttendanceStatisticsSource {
  Stream<Map<String, List<String>>> watchClasses();
  Future<AdminStudentAttendanceStatistics> loadForDate({
    required String dateKey,
    required Map<String, List<String>> classes,
  });
}

class FirestoreAdminStudentAttendanceStatisticsSource
    implements AdminStudentAttendanceStatisticsSource {
  FirestoreAdminStudentAttendanceStatisticsSource({
    FirebaseFirestore? firestore,
    ClassRegistryRepository? classRegistryRepository,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _classes = classRegistryRepository ??
            ClassRegistryRepository(
              firestore: firestore ?? FirebaseFirestore.instance,
            );

  final FirebaseFirestore _firestore;
  final ClassRegistryRepository _classes;

  @override
  Stream<Map<String, List<String>>> watchClasses() =>
      _classes.watchActiveClasses();

  @override
  Future<AdminStudentAttendanceStatistics> loadForDate({
    required String dateKey,
    required Map<String, List<String>> classes,
  }) async {
    final results = await Future.wait([
      _firestore.collection('students').get(),
      _firestore.collection('enrollments').where('active', isEqualTo: true).get(),
      _firestore.collection('attendance_records').where('dateKey', isEqualTo: dateKey).get(),
    ]);
    final studentDocs = results[0] as QuerySnapshot<Map<String, dynamic>>;
    final enrollmentDocs = results[1] as QuerySnapshot<Map<String, dynamic>>;
    final attendanceDocs = results[2] as QuerySnapshot<Map<String, dynamic>>;

    return AdminStudentAttendanceStatistics.build(
      students: studentDocs.docs.map((doc) => {...doc.data(), 'id': doc.id}),
      activeClasses: classes,
      activeEnrollments: enrollmentDocs.docs.map((doc) => doc.data()),
      attendanceDocuments: attendanceDocs.docs.map((doc) => doc.data()),
    );
  }
}

class AdminDashboardStudentAttendanceStatistics extends StatefulWidget {
  final AdminStudentAttendanceStatisticsSource? source;
  final ValueListenable<int>? refreshSignal;

  const AdminDashboardStudentAttendanceStatistics({
    super.key,
    this.source,
    this.refreshSignal,
  });

  @override
  State<AdminDashboardStudentAttendanceStatistics> createState() =>
      _AdminDashboardStudentAttendanceStatisticsState();
}

class _AdminDashboardStudentAttendanceStatisticsState
    extends State<AdminDashboardStudentAttendanceStatistics> {
  late AdminStudentAttendanceStatisticsSource _source;
  late Stream<Map<String, List<String>>> _classesStream;
  DateTime _selectedDate = DateTime.now();
  String? _lastQueryKey;
  Future<AdminStudentAttendanceStatistics>? _statisticsFuture;
  int _requestGeneration = 0;

  String get _dateKey => AttendanceRecord.dateKeyFor(_selectedDate);

  @override
  void initState() {
    super.initState();
    _source = widget.source ?? FirestoreAdminStudentAttendanceStatisticsSource();
    _classesStream = _source.watchClasses();
    widget.refreshSignal?.addListener(_handleDashboardRefresh);
  }

  @override
  void didUpdateWidget(covariant AdminDashboardStudentAttendanceStatistics oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) {
      oldWidget.refreshSignal?.removeListener(_handleDashboardRefresh);
      widget.refreshSignal?.addListener(_handleDashboardRefresh);
    }
    if (oldWidget.source != widget.source && widget.source != null) {
      _source = widget.source!;
      _retry();
    }
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_handleDashboardRefresh);
    super.dispose();
  }

  void _handleDashboardRefresh() {
    if (mounted) _retry();
  }

  void _retry() {
    setState(() {
      _requestGeneration++;
      _lastQueryKey = null;
      _statisticsFuture = null;
      _classesStream = _source.watchClasses();
    });
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _selectedDate = DateTime(selected.year, selected.month, selected.day);
      _requestGeneration++;
      _lastQueryKey = null;
      _statisticsFuture = null;
    });
  }

  Future<AdminStudentAttendanceStatistics> _load(
    Map<String, List<String>> classes,
  ) {
    final sortedClasses = classes.keys.toList()..sort();
    final registryKey = sortedClasses.map((name) {
      final sections = classes[name]!.toList()..sort();
      return name + ':' + sections.join(',');
    }).join('|');
    final queryKey = _dateKey + '|' + registryKey;
    if (_lastQueryKey != queryKey || _statisticsFuture == null) {
      _lastQueryKey = queryKey;
      final request = ++_requestGeneration;
      _statisticsFuture = _source
          .loadForDate(dateKey: _dateKey, classes: classes)
          .then((value) {
        if (!mounted || request != _requestGeneration) {
          throw StateError('Student statistics request was superseded.');
        }
        return value;
      });
    }
    return _statisticsFuture!;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Student & attendance statistics',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              tooltip: 'Refresh student attendance statistics',
              onPressed: _retry,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        Text(
          'School-wide totals, class and section performance, and attendance still pending.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(.65),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _selectDate,
          icon: const Icon(Icons.calendar_month_outlined),
          label: Text('Attendance date: ' + _dateKey),
        ),
        const SizedBox(height: 8),
        StreamBuilder<Map<String, List<String>>>(
          stream: _classesStream,
          builder: (context, classesSnapshot) {
            if (classesSnapshot.hasError) {
              return _message('Class information could not be loaded.', onRetry: _retry);
            }
            if (classesSnapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(18),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final classes = classesSnapshot.data ?? const <String, List<String>>{};
            return FutureBuilder<AdminStudentAttendanceStatistics>(
              future: _load(classes),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _message(
                    'Student and attendance statistics could not be loaded.',
                    onRetry: _retry,
                  );
                }
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(18),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final stats = snapshot.data;
                if (stats == null) {
                  return _message(
                    'Student and attendance statistics are unavailable.',
                    onRetry: _retry,
                  );
                }
                return _statisticsContent(stats);
              },
            );
          },
        ),
      ],
    );
  }

  Widget _statisticsContent(AdminStudentAttendanceStatistics stats) {
    final theme = Theme.of(context);
    final classes = stats.classes.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: theme.dividerColor.withOpacity(.35)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Overall school statistics',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 18,
                  runSpacing: 14,
                  children: [
                    _metric('Total students', stats.totalStudents),
                    _metric('Students with active courses', stats.enrolledStudents),
                    _metric('Students with pending attendance', stats.pendingStudents),
                    _metric('Pending attendance entries', stats.pendingEntries),
                  ],
                ),
                const SizedBox(height: 14),
                _percentageLine(
                  'Attendance completion',
                  stats.completionRate,
                  stats.recordedEntries.toString() + ' / ' + stats.expectedEntries.toString() +
                      ' active course entries recorded',
                ),
                const SizedBox(height: 10),
                _percentageLine(
                  'Attendance rate',
                  stats.attendanceRate,
                  'Based on recorded sessions; present + late count as attended, excused is excluded',
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _statusChip('Present', stats.present),
                    _statusChip('Absent', stats.absent),
                    _statusChip('Late', stats.late),
                    _statusChip('Excused', stats.excused),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Attendance is expected once per active student-course-section enrollment. Students without an active enrollment are included in total student counts but are not incorrectly marked absent.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (classes.isEmpty)
          _message('No student class records are available for this date.')
        else
          ...classes.map((classStats) => _classCard(classStats)),
      ],
    );
  }

  Widget _classCard(StudentAttendanceClassStats stats) {
    final theme = Theme.of(context);
    final sections = stats.sections.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor.withOpacity(.35)),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        title: Text(stats.name,
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        subtitle: Text(stats.registeredStudents.toString() +
            ' registered students · ' + stats.expectedStudents.toString() + ' actively enrolled'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(_formatPercent(stats.completionRate) + ' complete',
                style: theme.textTheme.labelLarge),
            if (stats.hasPendingAttendance)
              Text(stats.pendingEntries.toString() + ' pending',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.w700,
                  )),
          ],
        ),
        children: [
          _percentageLine(
            'Attendance completion',
            stats.completionRate,
            stats.recordedEntries.toString() + ' / ' + stats.expectedEntries.toString() +
                ' course entries recorded',
          ),
          const SizedBox(height: 8),
          _percentageLine(
            'Attendance rate',
            stats.attendanceRate,
            'Present ' + stats.present.toString() + ' · Absent ' + stats.absent.toString() +
                ' · Late ' + stats.late.toString() + ' · Excused ' + stats.excused.toString(),
          ),
          const SizedBox(height: 10),
          if (sections.isEmpty)
            const Text('No student sections are recorded for this class.')
          else
            ...sections.map(_sectionRow),
        ],
      ),
    );
  }

  Widget _sectionRow(StudentAttendanceGroupStats stats) {
    final theme = Theme.of(context);
    final pending = stats.pendingEntries > 0;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(.35),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Section ' + stats.name,
                    style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
              Text(stats.registeredStudents.toString() + ' students · ' +
                  stats.expectedStudents.toString() + ' enrolled'),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            stats.recordedEntries.toString() + '/' + stats.expectedEntries.toString() +
                ' attendance entries recorded · ' + stats.pendingEntries.toString() + ' pending',
            style: theme.textTheme.bodySmall?.copyWith(
              color: pending ? theme.colorScheme.error : null,
              fontWeight: pending ? FontWeight.w700 : null,
            ),
          ),
          if (stats.expectedEntries > 0) ...[
            const SizedBox(height: 7),
            LinearProgressIndicator(value: (stats.completionRate ?? 0) / 100, minHeight: 5),
          ] else
            Text('No active course enrollments in this section.',
                style: theme.textTheme.bodySmall),
          const SizedBox(height: 5),
          Text('Attendance rate: ' + _formatPercent(stats.attendanceRate),
              style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 3),
          Text(
            'Present ' + stats.present.toString() + ' · Absent ' + stats.absent.toString() +
                ' · Late ' + stats.late.toString() + ' · Excused ' + stats.excused.toString(),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, int value) => SizedBox(
        width: 145,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value.toString(),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );

  Widget _percentageLine(String label, double? value, String detail) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label,
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
            Text(_formatPercent(value),
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800)),
          ],
        ),
        const SizedBox(height: 5),
        LinearProgressIndicator(
          value: value == null ? 0 : (value / 100).clamp(0, 1).toDouble(),
          minHeight: 6,
        ),
        const SizedBox(height: 4),
        Text(detail, style: theme.textTheme.bodySmall),
      ],
    );
  }

  Widget _statusChip(String label, int count) => Chip(
        visualDensity: VisualDensity.compact,
        label: Text(label + ': ' + count.toString()),
      );

  String _formatPercent(double? value) =>
      value == null ? 'N/A' : value.toStringAsFixed(1) + '%';

  Widget _message(String message, {VoidCallback? onRetry}) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor.withOpacity(.35)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(child: Text(message)),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
