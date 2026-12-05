import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/data/models/attendance_report_summary.dart';
import 'package:school_system/data/repositories/attendance_repository.dart';
import 'package:school_system/data/repositories/class_registry_repository.dart';

/// Treat student-name lookup as optional enrichment: a failed profile read
/// must not hide otherwise valid attendance data. The UI falls back to IDs.
Future<Map<String, String>> loadStudentNamesOrEmpty({
  required Iterable<AttendanceRecord> records,
  required Future<Map<String, String>> Function(
    Iterable<AttendanceRecord> records,
  ) load,
}) async {
  try {
    return await load(records);
  } catch (_) {
    return const <String, String>{};
  }
}

class AdminClassDailyAttendance {
  final AttendanceReportSummary summary;
  final Map<String, AttendanceReportSummary> sectionSummaries;
  final List<AttendanceRecord> records;
  final Map<String, String> studentNames;

  AdminClassDailyAttendance({
    required Iterable<AttendanceRecord> records,
    Map<String, String> studentNames = const {},
  })  : records = List<AttendanceRecord>.unmodifiable(records),
        studentNames = Map<String, String>.unmodifiable(studentNames),
        summary = AttendanceReportSummary(records),
        sectionSummaries = _summarizeSections(records);

  static Map<String, AttendanceReportSummary> _summarizeSections(
    Iterable<AttendanceRecord> records,
  ) {
    final grouped = <String, List<AttendanceRecord>>{};
    for (final record in records) {
      grouped.putIfAbsent(record.section, () => []).add(record);
    }
    return Map<String, AttendanceReportSummary>.unmodifiable(
      grouped.map((section, rows) =>
          MapEntry(section, AttendanceReportSummary(rows))),
    );
  }
}

abstract class AdminDashboardDailyAttendanceSource {
  Stream<Map<String, List<String>>> watchClasses();
  Future<Map<String, AdminClassDailyAttendance>> loadForDate({
    required String dateKey,
    required Iterable<String> classNames,
  });
  Future<AdminClassDailyAttendance> loadOutsideActiveClassAttendance({
    required String dateKey,
    required Map<String, AdminClassDailyAttendance> summaries,
  });
}

class FirestoreAdminDashboardDailyAttendanceSource
    implements AdminDashboardDailyAttendanceSource {
  FirestoreAdminDashboardDailyAttendanceSource({
    FirebaseFirestore? firestore,
    ClassRegistryRepository? classRegistryRepository,
    AttendanceRepository? attendanceRepository,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _classes = classRegistryRepository ??
            ClassRegistryRepository(firestore: firestore ?? FirebaseFirestore.instance),
        _attendance = attendanceRepository ??
            AttendanceRepository(firestore: firestore ?? FirebaseFirestore.instance);

  final FirebaseFirestore _firestore;
  final ClassRegistryRepository _classes;
  final AttendanceRepository _attendance;

  @override
  Stream<Map<String, List<String>>> watchClasses() =>
      _classes.watchActiveClasses();

  @override
  Future<AdminClassDailyAttendance> loadOutsideActiveClassAttendance({
    required String dateKey,
    required Map<String, AdminClassDailyAttendance> summaries,
  }) async {
    final activeClassNames = summaries.keys.toSet();
    final snapshot = await _firestore
        .collection('attendance_records')
        .where('dateKey', isEqualTo: dateKey)
        .get();
    final outsideRecords = <AttendanceRecord>[];
    for (final document in snapshot.docs) {
      final record = AttendanceRecord.tryFromFirestore(document);
      if (record != null && !activeClassNames.contains(record.className)) {
        outsideRecords.add(record);
      }
    }
    final studentNames = await loadStudentNamesOrEmpty(
      records: outsideRecords,
      load: _loadStudentNames,
    );
    return AdminClassDailyAttendance(
      records: outsideRecords,
      studentNames: studentNames,
    );
  }

  @override
  Future<Map<String, AdminClassDailyAttendance>> loadForDate({
    required String dateKey,
    required Iterable<String> classNames,
  }) async {
    final names = classNames.toSet().toList()..sort();
    final rows = await Future.wait(names.map((className) async {
      final records = await _attendance.classDateForClass(className, dateKey);
      return MapEntry(className, records);
    }));
    final allRecords = rows.expand((entry) => entry.value).toList(growable: false);
    final studentNames = await loadStudentNamesOrEmpty(
      records: allRecords,
      load: _loadStudentNames,
    );
    return Map<String, AdminClassDailyAttendance>.unmodifiable(
      Map.fromEntries(rows.map((entry) => MapEntry(
        entry.key,
        AdminClassDailyAttendance(
          records: entry.value,
          studentNames: studentNames,
        ),
      ))),
    );
  }

  /// Resolve school student document IDs in bounded Firestore `whereIn` batches.
  /// Missing/legacy student documents are intentionally omitted so the UI can
  /// continue to identify those rows by their stored student ID.
  Future<Map<String, String>> _loadStudentNames(
    Iterable<AttendanceRecord> records,
  ) async {
    final ids = records.map((record) => record.studentId).toSet().toList()..sort();
    final names = <String, String>{};
    for (var offset = 0; offset < ids.length; offset += 30) {
      final batch = ids.skip(offset).take(30).toList(growable: false);
      final snapshot = await _firestore
          .collection('students')
          .where(FieldPath.documentId, whereIn: batch)
          .get();
      for (final document in snapshot.docs) {
        final value = document.data()['fullName'];
        if (value is String && value.trim().isNotEmpty) {
          names[document.id] = value.trim();
        }
      }
    }
    return Map<String, String>.unmodifiable(names);
  }
}

class AdminDashboardDailyAttendance extends StatefulWidget {
  final AdminDashboardDailyAttendanceSource? source;
  final ValueListenable<int>? refreshSignal;
  const AdminDashboardDailyAttendance({super.key, this.source, this.refreshSignal});

  @override
  State<AdminDashboardDailyAttendance> createState() =>
      _AdminDashboardDailyAttendanceState();
}

class _AdminDashboardDailyAttendanceState
    extends State<AdminDashboardDailyAttendance> {
  late AdminDashboardDailyAttendanceSource _source;
  late Stream<Map<String, List<String>>> _classesStream;
  DateTime _selectedDate = DateTime.now();
  Map<String, List<String>>? _lastClasses;
  String? _lastDateKey;
  Future<Map<String, AdminClassDailyAttendance>>? _attendanceFuture;
  Future<AdminClassDailyAttendance>? _outsideAttendanceFuture;
  int _requestGeneration = 0;

  String get _dateKey => AttendanceRecord.dateKeyFor(_selectedDate);

  @override
  void initState() {
    super.initState();
    _source = widget.source ?? FirestoreAdminDashboardDailyAttendanceSource();
    _classesStream = _source.watchClasses();
    widget.refreshSignal?.addListener(_handleDashboardRefresh);
  }

  @override
  void didUpdateWidget(covariant AdminDashboardDailyAttendance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) {
      oldWidget.refreshSignal?.removeListener(_handleDashboardRefresh);
      widget.refreshSignal?.addListener(_handleDashboardRefresh);
    }
  }

  void _handleDashboardRefresh() {
    if (mounted) _retry();
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_handleDashboardRefresh);
    super.dispose();
  }

  void _retry() {
    setState(() {
      _requestGeneration++;
      _lastClasses = null;
      _lastDateKey = null;
      _attendanceFuture = null;
      _outsideAttendanceFuture = null;
      _classesStream = _source.watchClasses();
    });
  }

  Future<Map<String, AdminClassDailyAttendance>> _load(
    Map<String, List<String>> classes,
  ) {
    final dateKey = _dateKey;
    if (!identical(_lastClasses, classes) ||
        _lastDateKey != dateKey ||
        _attendanceFuture == null) {
      _lastClasses = classes;
      _lastDateKey = dateKey;
      final request = ++_requestGeneration;
      _attendanceFuture = _source
          .loadForDate(dateKey: dateKey, classNames: classes.keys)
          .then((value) {
        if (!mounted || request != _requestGeneration) {
          throw StateError('Attendance request was superseded.');
        }
        return value;
      });
    }
    return _attendanceFuture!;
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
      _lastDateKey = null;
      _attendanceFuture = null;
      _outsideAttendanceFuture = null;
      _requestGeneration++;
    });
  }

  Future<AdminClassDailyAttendance> _outsideAttendanceFor(
    Map<String, AdminClassDailyAttendance> summaries,
  ) => _outsideAttendanceFuture ??= _source.loadOutsideActiveClassAttendance(
        dateKey: _dateKey,
        summaries: summaries,
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
        Row(
          children: [
            Expanded(
              child: Text('Daily attendance by class',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ),
            IconButton(
              tooltip: 'Refresh daily attendance',
              onPressed: _retry,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text('Review attendance for every active class on a selected date.',
            style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(.65))),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _selectDate,
          icon: const Icon(Icons.calendar_month_outlined),
          label: Text(_dateKey),
        ),
        const SizedBox(height: 8),
        StreamBuilder<Map<String, List<String>>>(
          stream: _classesStream,
          builder: (context, classesSnapshot) {
            if (classesSnapshot.hasError) {
              return _AttendanceMessage(
                message: 'Class information could not be loaded.',
                action: _retry,
              );
            }
            if (classesSnapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(18),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final classes =
                classesSnapshot.data ?? const <String, List<String>>{};
            if (classes.isEmpty) {
              return FutureBuilder<AdminClassDailyAttendance>(
                future: _outsideAttendanceFuture ??= _source.loadOutsideActiveClassAttendance(
                  dateKey: _dateKey,
                  summaries: const {},
                ),
                builder: (context, outsideSnapshot) {
                  if (outsideSnapshot.hasError) {
                    return _AttendanceMessage(
                      message: 'Attendance outside active classes could not be loaded.',
                      action: _retry,
                    );
                  }
                  if (outsideSnapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _AttendanceMessage(
                        message: 'No active classes are configured yet.',
                      ),
                      _OutsideClassAttendanceCard(
                        data: outsideSnapshot.data ?? AdminClassDailyAttendance(records: const []),
                      ),
                    ],
                  );
                },
              );
            }
            return FutureBuilder<Map<String, AdminClassDailyAttendance>>(
              future: _load(classes),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _AttendanceMessage(
                    message: 'Attendance for ' + _dateKey + ' could not be loaded.',
                    action: _retry,
                  );
                }
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(18),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final summaries = snapshot.data;
                if (summaries == null) {
                  return _AttendanceMessage(
                    message: 'Attendance for ' + _dateKey + ' is unavailable.',
                    action: _retry,
                  );
                }
                final names = classes.keys.toList()..sort(_compareClassNames);
                return FutureBuilder<AdminClassDailyAttendance>(
                  future: _outsideAttendanceFor(summaries),
                  builder: (context, outsideSnapshot) {
                    if (outsideSnapshot.hasError) {
                      return _AttendanceMessage(
                        message: 'Attendance outside active classes could not be counted.',
                        action: _retry,
                      );
                    }
                    if (outsideSnapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final recorded = summaries.values.fold<int>(
                      0,
                      (total, item) => total + item.summary.total,
                    );
                    final outsideAttendance = outsideSnapshot.data ?? AdminClassDailyAttendance(records: const []);
                    final outsideCount = outsideAttendance.summary.total;
                    if (recorded == 0 && outsideCount == 0) {
                      return _AttendanceMessage(
                        message: 'No attendance has been recorded for ' + _dateKey + '.',
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ...names.map((className) {
                          final data = summaries[className];
                          if (data == null) return const SizedBox.shrink();
                          return _DailyClassAttendanceCard(
                            className: className,
                            data: data,
                          );
                        }),
                        _OutsideClassAttendanceCard(data: outsideAttendance),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
        ],
      ),
    );
  }

  int _compareClassNames(String a, String b) {
    int rank(String value) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'nursery') return -2;
      if (normalized == 'prep' || normalized == 'kg') return -1;
      return int.tryParse(normalized) ?? 100000;
    }
    final comparison = rank(a).compareTo(rank(b));
    return comparison == 0
        ? a.toLowerCase().compareTo(b.toLowerCase())
        : comparison;
  }
}

class _DailyClassAttendanceCard extends StatelessWidget {
  final String className;
  final AdminClassDailyAttendance data;

  const _DailyClassAttendanceCard({required this.className, required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = data.summary;
    final sections = data.sectionSummaries.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final percentage = summary.percentage;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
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
            Row(children: [
              Expanded(
                child: Text(className,
                    style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700)),
              ),
              Text(summary.total.toString() + ' recorded',
                  style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _StatusChip(label: 'Present', count: summary.present),
              _StatusChip(label: 'Late', count: summary.late),
              _StatusChip(label: 'Absent', count: summary.absent),
              _StatusChip(label: 'Excused', count: summary.excused),
            ]),
            const SizedBox(height: 10),
            Text(
              percentage == null
                  ? 'Attendance rate: N/A (no eligible records)'
                  : 'Attendance rate: ' + percentage.toStringAsFixed(1) + '%',
              style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            if (sections.isNotEmpty) ...[
              const Divider(height: 20),
              Text('Sections', style: theme.textTheme.labelLarge),
              const SizedBox(height: 6),
              ...sections.map((entry) {
                final section = entry.value;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    Expanded(child: Text(entry.key, style: theme.textTheme.bodySmall)),
                    Text(
                      'P ' + section.present.toString() +
                      '  L ' + section.late.toString() +
                      '  A ' + section.absent.toString() +
                      '  E ' + section.excused.toString(),
                      style: theme.textTheme.bodySmall,
                    ),
                  ]),
                );
              }),
            ],
            if (data.records.isNotEmpty) ...[
              const Divider(height: 20),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                title: Text(
                  'View ' + data.records.length.toString() + ' student attendance records',
                  style: theme.textTheme.labelLarge,
                ),
                children: data.records.map((record) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(data.studentNames[record.studentId] ??
                      'Student ID: ' + record.studentId),
                  isThreeLine: data.studentNames.containsKey(record.studentId),
                  subtitle: Text(record.section + ' • ' + record.courseId),
                  trailing: Text(
                    record.status.name.toUpperCase(),
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: record.status == AttendanceStatus.absent
                          ? theme.colorScheme.error
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                )).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final int count;
  const _StatusChip({required this.label, required this.count});

  @override
  Widget build(BuildContext context) => Chip(
        visualDensity: VisualDensity.compact,
        label: Text(label + ': ' + count.toString()),
      );
}

class _AttendanceMessage extends StatelessWidget {
  final String message;
  final VoidCallback? action;
  const _AttendanceMessage({required this.message, this.action});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withOpacity(.35)),
      ),
      child: Row(children: [
        Expanded(child: Text(message)),
        if (action != null)
          TextButton(onPressed: action, child: const Text('Retry')),
      ]),
    );
  }
}

class _OutsideClassAttendanceCard extends StatelessWidget {
  final AdminClassDailyAttendance data;

  const _OutsideClassAttendanceCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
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
            Row(
              children: [
                Icon(Icons.info_outline, color: theme.colorScheme.secondary),
                const SizedBox(width: 12),
                const Expanded(child: Text('Attendance outside active classes')),
                Text(
                  data.summary.total.toString(),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            if (data.records.isNotEmpty) ...[
              const Divider(height: 20),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                title: Text(
                  'View ' + data.records.length.toString() +
                      ' student attendance records',
                  style: theme.textTheme.labelLarge,
                ),
                children: data.records.map((record) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    data.studentNames[record.studentId] ??
                        'Student ID: ' + record.studentId,
                  ),
                  isThreeLine: data.studentNames.containsKey(record.studentId),
                  subtitle: Text(
                    record.className + ' • ' + record.section +
                        ' • ' + record.courseId,
                  ),
                  trailing: Text(
                    record.status.name.toUpperCase(),
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: record.status == AttendanceStatus.absent
                          ? theme.colorScheme.error
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                )).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
