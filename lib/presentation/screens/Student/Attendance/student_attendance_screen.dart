import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/data/repositories/attendance_repository.dart';
import 'package:school_system/data/utils/student_attendance_history.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';

class StudentAttendanceScreen extends StatefulWidget {
  const StudentAttendanceScreen({
    super.key,
    this.authUid,
    this.loadAttendance,
  });

  /// Optional seams allow deterministic screen tests without Firebase.
  final String? authUid;
  final Future<List<AttendanceRecord>> Function(String authUid)? loadAttendance;
  @override
  State<StudentAttendanceScreen> createState() => _StudentAttendanceScreenState();
}

class _StudentAttendanceScreenState extends State<StudentAttendanceScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late Future<List<AttendanceRecord>> _future;
  String? _uid;
  AttendanceStatus? _monthlyStatusFilter;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _future = Future.value([]);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _load(String uid) {
    if (_uid == uid) return;
    _uid = uid;
    _future = _loadAttendance(uid);
  }

  Future<List<AttendanceRecord>> _loadAttendance(String authUid) async {
    final loader = widget.loadAttendance;
    if (loader != null) return loader(authUid);
    final repository = AttendanceRepository();
    final studentId = await repository.studentIdForAuthUid(authUid);
    if (studentId == null) {
      throw StateError(
        'This login is not linked to a school student record yet. Ask the administrator to open Manage Students, edit your school student record, choose “Link student login account”, select your login account, and save. Then return here and tap Retry.',
      );
    }
    return repository.studentHistory(studentId);
  }

  Future<void> _refresh(String uid) async {
    final next = _loadAttendance(uid);
    setState(() {
      _future = next;
    });
    try {
      await next;
    } catch (_) {
      // FutureBuilder displays the error and keeps Retry available.
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = widget.authUid ?? context.watch<AuthViewModel>().userData?.uid;
    if (uid == null || uid.trim().isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    _load(uid);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance'),
        actions: [
          IconButton(
            tooltip: 'Refresh attendance',
            onPressed: () => _refresh(uid),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<AttendanceRecord>>(
        future: _future,
        builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) return _error(uid, snapshot.error);
              final records = snapshot.data ?? [];
              if (records.isEmpty) return _empty(theme);
              records.sort((a, b) => b.dateKey.compareTo(a.dateKey));
              final eligible = records
                  .where((r) => r.status != AttendanceStatus.excused)
                  .toList();
              final attended = eligible
                  .where((r) =>
                      r.status == AttendanceStatus.present ||
                      r.status == AttendanceStatus.late)
                  .length;
              final rate = eligible.isEmpty ? null : attended / eligible.length;
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Overall attendance',
                                style: theme.textTheme.titleMedium),
                            const SizedBox(height: 8),
                            Text(
                              rate == null
                                  ? 'N/A'
                                  : '${(rate * 100).round()}%',
                              style: theme.textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(value: rate),
                            const SizedBox(height: 8),
                            Text(
                              '$attended attended out of ${eligible.length} non-excused records',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  TabBar(
                    controller: _tabs,
                    tabs: const [Tab(text: 'Weekly'), Tab(text: 'Monthly')],
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabs,
                      children: [
                        _weekly(records, theme),
                        _monthly(records, theme),
                      ],
                    ),
                  ),
                ],
              );
        },
      ),
    );
  }

  Widget _weekly(List<AttendanceRecord> records, ThemeData theme) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final end = start.add(const Duration(days: 7));
    final week = records.where((r) {
      final d = DateTime.tryParse(r.dateKey);
      return d != null && !d.isBefore(start) && d.isBefore(end);
    }).toList();
    final eligible =
        week.where((r) => r.status != AttendanceStatus.excused).toList();
    final count = eligible
        .where((r) =>
            r.status == AttendanceStatus.present ||
            r.status == AttendanceStatus.late)
        .length;
    final rate = eligible.isEmpty ? null : count / eligible.length;
    // Absence history is historical, not limited to the current/future week.
    final absent = studentAbsenceHistory(records);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('This week', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(
                  rate == null
                      ? 'No records this week'
                      : '${(rate * 100).round()}% attendance',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(7, (i) {
                    final day = start.add(Duration(days: i));
                    final key = AttendanceRecord.dateKeyFor(day);
                    final dayRecords = week.where((r) => r.dateKey == key);
                    final status = studentAttendanceDayStatus(dayRecords);
                    final color = switch (status) {
                      StudentAttendanceDayStatus.noRecords =>
                        theme.disabledColor,
                      StudentAttendanceDayStatus.attended => Colors.green,
                      StudentAttendanceDayStatus.absent => Colors.red,
                      StudentAttendanceDayStatus.excused =>
                        theme.colorScheme.tertiary,
                      StudentAttendanceDayStatus.mixed =>
                        theme.colorScheme.secondary,
                    };
                    final height = switch (status) {
                      StudentAttendanceDayStatus.noRecords => 8.0,
                      StudentAttendanceDayStatus.attended => 64.0,
                      StudentAttendanceDayStatus.absent => 20.0,
                      StudentAttendanceDayStatus.excused => 12.0,
                      StudentAttendanceDayStatus.mixed => 36.0,
                    };
                    final label = switch (status) {
                      StudentAttendanceDayStatus.noRecords => 'No records',
                      StudentAttendanceDayStatus.attended => 'Attended',
                      StudentAttendanceDayStatus.absent => 'Absent in all recorded courses',
                      StudentAttendanceDayStatus.excused => 'Excused',
                      StudentAttendanceDayStatus.mixed => 'Mixed course statuses — review records',
                    };
                    return Column(
                      children: [
                        Tooltip(
                          message: label,
                          child: Container(
                            width: 22,
                            height: height,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(['M', 'T', 'W', 'T', 'F', 'S', 'S'][i]),
                      ],
                    );
                  }),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    _legend(theme, Colors.green, 'Attended'),
                    _legend(theme, Colors.red, 'All absent'),
                    _legend(theme, theme.colorScheme.secondary, 'Mixed'),
                    _legend(theme, theme.colorScheme.tertiary, 'Excused'),
                    _legend(theme, theme.disabledColor, 'No records'),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text('Absence history', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        ...absent.map((r) => _tile(r)),
        if (absent.isEmpty) const ListTile(title: Text('No absences recorded.')),
      ],
    );
  }

  Widget _legend(ThemeData theme, Color color, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 4),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      );

  Widget _monthly(List<AttendanceRecord> records, ThemeData theme) {
    // Show every month with saved attendance, not an arbitrary six-month
    // window that silently hides older school history.
    final months = studentAttendanceRecordedMonths(records);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Filter daily records', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('All'),
              selected: _monthlyStatusFilter == null,
              onSelected: (_) => setState(() => _monthlyStatusFilter = null),
            ),
            ...AttendanceStatus.values.map((status) => ChoiceChip(
                  label: Text(_attendanceStatusLabel(status)),
                  selected: _monthlyStatusFilter == status,
                  onSelected: (_) => setState(() => _monthlyStatusFilter = status),
                )),
          ],
        ),
        const SizedBox(height: 12),
        ...months.map((m) {
        final group = records.where((r) {
          final d = DateTime.tryParse(r.dateKey);
          return d != null && d.year == m.year && d.month == m.month;
        }).toList()
          ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
        // Monthly percentages always use all records; the filter affects rows only.
        final visibleGroup = _monthlyStatusFilter == null
            ? group
            : group.where((r) => r.status == _monthlyStatusFilter).toList();
        final eligible =
            group.where((r) => r.status != AttendanceStatus.excused).toList();
        final attended = eligible
            .where((r) =>
                r.status == AttendanceStatus.present ||
                r.status == AttendanceStatus.late)
            .length;
        final pct = eligible.isEmpty ? null : attended / eligible.length;
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ExpansionTile(
            key: PageStorageKey<String>('attendance-${m.year}-${m.month}'),
            initiallyExpanded: true,
            title: Text('${_month(m.month)} ${m.year}',
                style: theme.textTheme.titleMedium),
            subtitle: Text(pct == null
                ? 'N/A • No eligible records'
                : '${(pct * 100).round()}% • $attended of ${eligible.length} non-excused records'),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: LinearProgressIndicator(value: pct),
              ),
              if (visibleGroup.isEmpty)
                ListTile(
                  title: Text(group.isEmpty
                      ? 'No daily records in this month.'
                      : 'No ${_monthlyStatusFilter == null ? 'matching' : _attendanceStatusLabel(_monthlyStatusFilter!)} records in this month.'),
                ),
              ...visibleGroup.map((record) => ListTile(
                    dense: true,
                    leading: Icon(
                      _attendanceStatusIcon(record.status),
                      color: _attendanceStatusColor(theme, record.status),
                    ),
                    title: Text(record.dateKey),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${record.courseId} • ${record.className}/${record.section}',
                        ),
                        if (record.note != null && record.note!.trim().isNotEmpty)
                          Text(record.note!.trim()),
                      ],
                    ),
                    trailing: Text(_attendanceStatusLabel(record.status)),
                  )),
            ],
          ),
        );
      }),
      ],
    );
  }


  String _attendanceStatusLabel(AttendanceStatus status) => switch (status) {
        AttendanceStatus.present => 'Present',
        AttendanceStatus.absent => 'Absent',
        AttendanceStatus.late => 'Late',
        AttendanceStatus.excused => 'Excused',
      };

  IconData _attendanceStatusIcon(AttendanceStatus status) => switch (status) {
        AttendanceStatus.present => Icons.check_circle_outline,
        AttendanceStatus.absent => Icons.cancel_outlined,
        AttendanceStatus.late => Icons.schedule,
        AttendanceStatus.excused => Icons.event_busy_outlined,
      };

  Color _attendanceStatusColor(ThemeData theme, AttendanceStatus status) =>
      switch (status) {
        AttendanceStatus.present => Colors.green,
        AttendanceStatus.absent => theme.colorScheme.error,
        AttendanceStatus.late => theme.colorScheme.tertiary,
        AttendanceStatus.excused => theme.colorScheme.secondary,
      };

  Widget _tile(AttendanceRecord r) => Card(
        child: ListTile(
          leading: const Icon(Icons.event, color: Colors.red),
          title: Text(r.dateKey),
          subtitle: Text('${r.courseId} • ${r.className}/${r.section}'),
          trailing: const Text('Absent'),
        ),
      );

  Widget _empty(ThemeData t) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.event_available,
                  size: 56, color: t.colorScheme.primary),
              const SizedBox(height: 12),
              Text('No attendance records yet',
                  style: t.textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text(
                'Records will appear after your teachers mark attendance.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );

  String _attendanceErrorMessage(Object? error) {
    if (error is StateError) {
      return error.message.toString().replaceFirst('Bad state: ', '');
    }
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Attendance access was denied by Firebase security rules. Please contact the school administrator. (permission-denied)';
        case 'failed-precondition':
          return 'Attendance could not be queried because a required Firestore index or database condition is missing. Please contact the school administrator. (failed-precondition)';
        case 'unauthenticated':
          return 'Your login session is no longer valid. Please sign in again. (unauthenticated)';
        case 'unavailable':
        case 'deadline-exceeded':
          return 'The attendance service is temporarily unavailable. Check your connection and retry. (${error.code})';
        case 'resource-exhausted':
          return 'The attendance service has reached a usage limit. Please contact the school administrator. (resource-exhausted)';
        default:
          return 'Attendance could not be loaded because of a Firebase error. Please contact the school administrator. (${error.code})';
      }
    }
    return 'Attendance could not be loaded because of an unexpected app error. Please retry; if it continues, contact the school administrator.';
  }

  Widget _error(String uid, Object? error) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48),
              const SizedBox(height: 12),
              Text(
                _attendanceErrorMessage(error),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _future = _loadAttendance(uid);
                  });
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );

  String _month(int m) => const [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December'
      ][m - 1];
}
