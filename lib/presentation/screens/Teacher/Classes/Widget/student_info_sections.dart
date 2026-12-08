import 'package:flutter/material.dart';
import 'package:school_system/data/models/attendance_record.dart';
import 'package:school_system/data/models/mark_record.dart';

class StudentInfoSections extends StatelessWidget {
  final Map<String, dynamic> studentData;
  final Map<String, dynamic> classData;
  final List<AttendanceRecord> attendanceRecords;
  final bool attendanceLoading;
  final String? attendanceError;
  final VoidCallback onRetryAttendance;
  final Stream<List<MarkRecord>>? assessmentMarksStream;
  final int marksRevision;
  final VoidCallback onRetryAssessmentMarks;
  final String? contactPhone;
  final bool contactPhoneLoading;
  final String? contactPhoneError;
  final VoidCallback onRetryContactPhone;
  final VoidCallback onCallContact;
  final VoidCallback onMessageContact;

  const StudentInfoSections({
    super.key,
    required this.studentData,
    required this.classData,
    this.attendanceRecords = const [],
    this.attendanceLoading = false,
    this.attendanceError,
    this.onRetryAttendance = _noOp,
    this.assessmentMarksStream,
    this.marksRevision = 0,
    this.onRetryAssessmentMarks = _noOp,
    this.contactPhone,
    this.contactPhoneLoading = false,
    this.contactPhoneError,
    this.onRetryContactPhone = _noOp,
    this.onCallContact = _noOp,
    this.onMessageContact = _noOp,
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
          _assessmentCard(context),
          const SizedBox(height: 12),
          _parentContactCard(context),
        ],
      ),
    );
  }

  Widget _parentContactCard(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Saved contact',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (contactPhoneLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (contactPhoneError != null)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      contactPhoneError!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onRetryContactPhone,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              )
            else if (contactPhone == null || contactPhone!.trim().isEmpty)
              const Text('No contact phone number is recorded for this student.')
            else ...[
              Row(
                children: [
                  Icon(Icons.phone_outlined, color: theme.colorScheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SelectableText(
                      contactPhone!,
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onCallContact,
                      icon: const Icon(Icons.call),
                      label: const Text('Call contact'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onMessageContact,
                      icon: const Icon(Icons.message),
                      label: const Text('Message'),
                    ),
                  ),
                ],
              ),
              Text(
                'Call opens the phone dialer. Message opens the SMS composer; it does not send automatically.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _assessmentCard(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Assessment results',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (assessmentMarksStream == null)
              const Text('Assessment results are unavailable.')
            else
              StreamBuilder<List<MarkRecord>>(
                key: ValueKey(marksRevision),
                stream: assessmentMarksStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Assessment results could not be loaded. Please retry.',
                            style: TextStyle(color: theme.colorScheme.error)),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: onRetryAssessmentMarks,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                          ),
                        ),
                      ],
                    );
                  }
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }
                  final marks = snapshot.data ?? const <MarkRecord>[];
                  if (marks.isEmpty) {
                    return const Text('No assessment results are recorded for this student in this class yet.');
                  }
                  final recentMarks = [...marks]
                    ..sort((a, b) => b.date.compareTo(a.date));
                  final average = marks.fold<double>(
                        0,
                        (sum, mark) => sum + mark.percentage,
                      ) /
                      marks.length;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Chip(
                        label: Text('Average: ${average.toStringAsFixed(1)}%'),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Assessment performance trend',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      ...recentMarks.take(6).map((mark) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        mark.assessmentTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      '${mark.percentage.toStringAsFixed(1)}%',
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(5),
                                  child: LinearProgressIndicator(
                                    value: mark.percentage / 100,
                                    minHeight: 7,
                                    backgroundColor:
                                        theme.colorScheme.surfaceContainerHighest,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${mark.assessmentType} • ${_formatMarkDate(mark.date)}',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          )),
                      if (recentMarks.length > 6)
                        Text(
                          'Showing the 6 most recent assessments.',
                          style: theme.textTheme.bodySmall,
                        ),
                      const SizedBox(height: 8),
                      const Divider(),
                      ...recentMarks.take(10).map((mark) => ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(mark.assessmentTitle),
                            subtitle: Text(
                              '${mark.assessmentType} • ${_formatMarkDate(mark.date)}',
                            ),
                            trailing: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${_formatScore(mark.score)} / ${_formatScore(mark.maxScore)}',
                                  style: theme.textTheme.labelLarge
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                Text('${mark.percentage.toStringAsFixed(1)}%',
                                    style: theme.textTheme.bodySmall),
                              ],
                            ),
                          )),
                      if (recentMarks.length > 10)
                        Text('Showing the 10 most recent of ${recentMarks.length} results.',
                            style: theme.textTheme.bodySmall),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  String _formatScore(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(1);

  String _formatMarkDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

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
    // Excused days are excluded from the attendance-rate denominator.
    // Late arrivals count as attended, alongside present records.
    final eligibleDays = present + absent + late;
    final attendedDays = present + late;
    final attendanceRate =
        eligibleDays == 0 ? null : attendedDays / eligibleDays * 100;
    // Keep the same attendance policy as the overall rate: late is attended,
    // absent is eligible, and excused days are excluded.
    final monthlyCounts = <String, List<int>>{};
    for (final record in attendanceRecords) {
      if (record.dateKey.length < 7) continue;
      final monthKey = record.dateKey.substring(0, 7);
      final counts = monthlyCounts.putIfAbsent(monthKey, () => [0, 0, 0]);
      switch (record.status) {
        case AttendanceStatus.present:
        case AttendanceStatus.late:
          counts[0]++;
          counts[1]++;
          break;
        case AttendanceStatus.absent:
          counts[1]++;
          break;
        case AttendanceStatus.excused:
          counts[2]++;
          break;
      }
    }
    final monthlyKeys = monthlyCounts.keys.toList()
      ..sort((a, b) => b.compareTo(a));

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
              Text(
                attendanceRate == null
                    ? 'Attendance rate unavailable (no eligible days recorded)'
                    : 'Attendance rate: ${attendanceRate.toStringAsFixed(1)}%',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
              if (attendanceRate != null) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: attendanceRate / 100,
                    minHeight: 8,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$attendedDays attended out of $eligibleDays eligible days; '
                  '$excused excused ${excused == 1 ? "day" : "days"} excluded.',
                  style: theme.textTheme.bodySmall,
                ),
              ] else
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '$excused excused ${excused == 1 ? "day" : "days"} excluded.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              const SizedBox(height: 12),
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
              if (monthlyKeys.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Monthly attendance trend',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                ...monthlyKeys.take(6).map((monthKey) {
                  final counts = monthlyCounts[monthKey]!;
                  final monthEligible = counts[1];
                  final monthRate = monthEligible == 0
                      ? null
                      : counts[0] / monthEligible * 100;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Expanded(child: Text(_formatMonth(monthKey))),
                        Text(
                          monthRate == null
                              ? 'No eligible days'
                              : '${monthRate.toStringAsFixed(1)}% '
                                  '(${counts[0]}/$monthEligible)',
                          style: theme.textTheme.labelLarge,
                        ),
                      ],
                    ),
                  );
                }),
                if (monthlyKeys.length > 6)
                  Text(
                    'Showing the 6 most recent months.',
                    style: theme.textTheme.bodySmall,
                  ),
              ],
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

  String _formatMonth(String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length != 2) return monthKey;
    const names = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    final month = int.tryParse(parts[1]);
    if (month == null || month < 1 || month > 12) return monthKey;
    return '${names[month - 1]} ${parts[0]}';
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
