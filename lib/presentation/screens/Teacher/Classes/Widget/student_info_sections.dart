import 'package:flutter/material.dart';

class StudentInfoSections extends StatelessWidget {
  final Map<String, dynamic> studentData;
  final Map<String, dynamic> classData;

  const StudentInfoSections({
    super.key,
    required this.studentData,
    required this.classData,
  });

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
                      'Attendance history, marks, parent contact details and messaging are not shown here because this teacher roster does not currently provide those student profile details.',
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
    final parts = name.trim().split(RegExp(r'\\s+')).where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) return 'S';
    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }
}
