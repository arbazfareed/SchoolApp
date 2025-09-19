// lib/presentation/screens/Teacher/Classes/Widget/class_action_cards.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

class ClassActionCards extends StatelessWidget {
  final Function(String) onActionTap;
  final bool isLoading;

  const ClassActionCards({
    super.key,
    required this.onActionTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return _buildShimmerCards(context);
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: _getActionCards(),
      ),
    );
  }

  Widget _buildShimmerCards(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: List.generate(4, (index) {
          return Container(
            margin: EdgeInsets.only(bottom: index < 3 ? 16 : 0),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.cardColor, // ✅ dynamic for dark/light mode
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                const ShimmerLoader(
                  width: 48,
                  height: 48,
                  borderRadius: BorderRadius.all(Radius.circular(24)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      ShimmerLoader(width: 150, height: 18),
                      SizedBox(height: 4),
                      ShimmerLoader(width: 200, height: 14),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                const ShimmerLoader(width: 20, height: 20),
              ],
            ),
          );
        }),
      ),
    );
  }

  List<Widget> _getActionCards() {
    final actions = [
      {
        'id': 'attendance',
        'title': 'Mark Attendance',
        'subtitle': 'Track daily student attendance',
        'icon': Icons.co_present,
        'color': const Color(0xFF1173d4),
      },
      {
        'id': 'marks',
        'title': 'Add/View Marks',
        'subtitle': 'Enter and review student grades',
        'icon': Icons.grading,
        'color': const Color(0xFF1173d4),
      },
      {
        'id': 'assignments',
        'title': 'Assignments & Materials',
        'subtitle': 'Manage class resources',
        'icon': Icons.assignment,
        'color': const Color(0xFF1173d4),
      },
      {
        'id': 'students',
        'title': 'View Student List',
        'subtitle': 'Access student information',
        'icon': Icons.groups,
        'color': const Color(0xFF1173d4),
      },
    ];

    return actions.asMap().entries.map((entry) {
      final index = entry.key;
      final action = entry.value;

      return Container(
        margin: EdgeInsets.only(bottom: index < actions.length - 1 ? 16 : 0),
        child: _ActionCard(
          title: action['title'] as String,
          subtitle: action['subtitle'] as String,
          icon: action['icon'] as IconData,
          color: action['color'] as Color,
          onTap: () => onActionTap(action['id'] as String),
        ),
      );
    }).toList();
  }
}

class _ActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor, // ✅ theme-based background
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon Container
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                icon,
                color: color,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),

            // Text Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.textTheme.titleMedium?.color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color:
                      theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),

            // Chevron Icon
            Icon(
              Icons.chevron_right,
              color: theme.textTheme.bodySmall?.color?.withOpacity(0.5),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
