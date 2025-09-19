// lib/presentation/widgets/Teacher/upcoming_classes_section.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

class UpcomingClassesSection extends StatelessWidget {
  final bool isLoading;

  const UpcomingClassesSection({
    super.key,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Title
        if (isLoading)
          const ShimmerLoader(width: 150, height: 24)
        else
          Text(
            'Upcoming Classes',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.textTheme.titleLarge?.color,
            ),
          ),
        const SizedBox(height: 12),

        // Classes List
        if (isLoading)
          _buildShimmerClassesList()
        else
          _buildClassesList(context),
      ],
    );
  }

  Widget _buildShimmerClassesList() {
    return SizedBox(
      height: 160,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: 3,
        itemBuilder: (context, index) {
          return Container(
            width: 180,
            margin: EdgeInsets.only(right: index < 2 ? 16 : 0),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerLoader(
                  width: 180,
                  height: 100,
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                SizedBox(height: 8),
                ShimmerLoader(width: 120, height: 16),
                SizedBox(height: 4),
                ShimmerLoader(width: 100, height: 14),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildClassesList(BuildContext context) {
    final classes = _getDummyClasses();

    return SizedBox(
      height: 160,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: classes.length,
        itemBuilder: (context, index) {
          final classItem = classes[index];
          return Container(
            width: 180,
            margin: EdgeInsets.only(right: index < classes.length - 1 ? 16 : 0),
            child: _ClassCard(
              className: classItem['name']!,
              time: classItem['time']!,
              subject: classItem['subject']!,
              color: classItem['color'] as Color,
              onTap: () => _onClassTap(context, classItem),
            ),
          );
        },
      ),
    );
  }

  void _onClassTap(BuildContext context, Map<String, dynamic> classItem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Opening ${classItem['name']} class'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  List<Map<String, dynamic>> _getDummyClasses() {
    return [
      {
        'name': 'Math 101',
        'subject': 'Mathematics',
        'time': '8:00 - 9:00 AM',
        'color': Colors.blue,
      },
      {
        'name': 'History 202',
        'subject': 'World History',
        'time': '9:30 - 10:30 AM',
        'color': Colors.green,
      },
      {
        'name': 'Science 303',
        'subject': 'Physics',
        'time': '11:00 AM - 12:00 PM',
        'color': Colors.purple,
      },
    ];
  }
}

class _ClassCard extends StatelessWidget {
  final String className;
  final String subject;
  final String time;
  final Color color;
  final VoidCallback? onTap;

  const _ClassCard({
    required this.className,
    required this.subject,
    required this.time,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Class Image/Icon
            Container(
              height: 100,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    color.withOpacity(0.8),
                    color.withOpacity(0.6),
                  ],
                ),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
              ),
              child: Center(
                child: Icon(
                  _getSubjectIcon(subject),
                  size: 32,
                  color: Colors.white,
                ),
              ),
            ),

            // Class Info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      className,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.textTheme.titleSmall?.color,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      time,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getSubjectIcon(String subject) {
    switch (subject.toLowerCase()) {
      case 'mathematics':
      case 'math':
        return Icons.calculate;
      case 'world history':
      case 'history':
        return Icons.history_edu;
      case 'physics':
      case 'science':
        return Icons.science;
      case 'chemistry':
        return Icons.biotech;
      case 'english':
        return Icons.book;
      case 'art':
        return Icons.palette;
      default:
        return Icons.school;
    }
  }
}