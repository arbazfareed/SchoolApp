import 'package:flutter/material.dart';
import 'package:school_system/data/models/attendance_record.dart';

class StudentInfoSections extends StatelessWidget {
  final Map<String, dynamic> studentData;
  final Map<String, dynamic> classData;
  final List<AttendanceRecord> attendanceRecords;
  final bool attendanceLoading;
  final String? attendanceError;
  final VoidCallback onRetryAttendance;

  const StudentInfoSections({
    super.key,
    required this.studentData,
    required this.classData,
    this.attendanceRecords = const [],
    this.attendanceLoading = false,
    this.attendanceError,
    this.onRetryAttendance = _noOp,
  });

  static void _noOp() {}

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = (studentData['name'] ?? 'Student').toString();
    final roll = (studentData['rollNo'] ?? '—').toString();
    final className = (classData['class'] ?? classData['className'] ?? '—').toString();
    final section = (classData['section'] ?? '—').toString();
    final course = (classData['subject'] ?? classData['courseName'] ?? 'Course').toString();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 52,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Text(
              _initials(name),
              style: theme.textTheme.headlineMedium?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(name, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text('Roll number: $roll', style: theme.textTheme.bodyLarge),
          const SizedBox(height: 24),
          _detailCard(context, 'Current class placement', [
            _detailRow(context, 'Class', className),
            _detailRow(context, 'Section', section),
            _detailRow(context, 'Course', course),
          ]),
          const SizedBox(height: 12),
          _attendanceCard(context),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Marks, parent contact details and messaging are not available in this teacher student profile.',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _attendanceCard(BuildContext context) {
    final theme = Theme.of(context);
    final present = attendanceRecords
        .where((record) => record.status == AttendanceStatus.present)
        .length;
    final absent = attendanceRecords
        .where((record) => record.status == AttendanceStatus.absent)
        .length;
    final late = attendanceRecords
        .where((record) => record.status == AttendanceStatus.late)
        .length;
    final excused = attendanceRecords
        .where((record) => record.status == AttendanceStatus.excused)
        .length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Attendance history',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (attendanceLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (attendanceError != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(attendanceError!,
                      style: TextStyle(color: theme.colorScheme.error)),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: onRetryAttendance,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ),
                ],
              )
            else if (attendanceRecords.isEmpty)
              const Text('No attendance records are available for this student in this class yet.')
            else ...[
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  _attendanceCount(context, 'Present', present),
                  _attendanceCount(context, 'Absent', absent),
                  _attendanceCount(context, 'Late', late),
                  _attendanceCount(context, 'Excused', excused),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(),
              ...attendanceRecords.take(10).map((record) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(_formatDate(record.dateKey)),
                    subtitle: record.note == null || record.note!.trim().isEmpty
                        ? null
                        : Text(record.note!),
                    trailing: Text(
                      record.status.name[0].toUpperCase() +
                          record.status.name.substring(1),
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: record.status == AttendanceStatus.absent
                            ? theme.colorScheme.error
                            : theme.colorScheme.primary,
                      ),
                    ),
                  )),
              if (attendanceRecords.length > 10)
                Text('Showing the 10 most recent of ${attendanceRecords.length} records.',
                    style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }

  Widget _attendanceCount(BuildContext context, String label, int count) =>
      Chip(label: Text('$label: $count'));

  String _formatDate(String dateKey) {
    final parts = dateKey.split('-');
    if (parts.length != 3) return dateKey;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  Widget _detailCard(BuildContext context, String title, List<Widget> rows) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...rows,
          ],
        ),
      ),
    );
  }

  Widget _detailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)),
          const SizedBox(width: 12),
          Flexible(child: Text(value, textAlign: TextAlign.end, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) return 'S';
    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }
}
