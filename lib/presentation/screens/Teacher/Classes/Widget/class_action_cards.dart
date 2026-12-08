import 'package:flutter/material.dart';

class ClassActionCards extends StatelessWidget {
  final ValueChanged<String> onActionTap;

  const ClassActionCards({
    super.key,
    required this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: _actions.map((action) {
          final index = _actions.indexOf(action);
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == _actions.length - 1 ? 0 : 16,
            ),
            child: _ActionCard(
              title: action.title,
              subtitle: action.subtitle,
              icon: action.icon,
              onTap: () => onActionTap(action.id),
            ),
          );
        }).toList(),
      ),
    );
  }

  static const _actions = <_ClassAction>[
    _ClassAction(
      id: 'attendance',
      title: 'Mark Attendance',
      subtitle: 'Track daily student attendance',
      icon: Icons.co_present,
    ),
    _ClassAction(
      id: 'attendance_report',
      title: 'Attendance Report',
      subtitle: 'Review class attendance across a date range',
      icon: Icons.assessment_outlined,
    ),
    _ClassAction(
      id: 'assessment_report',
      title: 'Assessment Report',
      subtitle: 'Review class results across a date range',
      icon: Icons.bar_chart_outlined,
    ),
    _ClassAction(
      id: 'marks',
      title: 'Add/View Marks',
      subtitle: 'Enter and review student grades',
      icon: Icons.grading,
    ),
    _ClassAction(
      id: 'students',
      title: 'View Student List',
      subtitle: 'Access the students enrolled in this class',
      icon: Icons.groups,
    ),
  ];
}

class _ClassAction {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;

  const _ClassAction({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}

class _ActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: theme.colorScheme.onSurfaceVariant,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
