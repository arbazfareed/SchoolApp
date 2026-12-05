import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

/// Dashboard entry point for the teacher's authenticated, server-scoped timetable.
class TeacherTimetableShortcut extends StatelessWidget {
  const TeacherTimetableShortcut({super.key, this.isLoading = false, this.onTap});

  final bool isLoading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('My Timetable', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        if (isLoading)
          const ShimmerLoader(width: double.infinity, height: 76, borderRadius: BorderRadius.all(Radius.circular(12)))
        else
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.calendar_month_outlined)),
              title: const Text('View weekly timetable'),
              subtitle: const Text('See your assigned subjects, classes and period times'),
              trailing: const Icon(Icons.chevron_right),
              onTap: onTap,
            ),
          ),
      ],
    );
  }
}
