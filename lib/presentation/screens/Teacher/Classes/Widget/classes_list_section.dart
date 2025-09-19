// lib/presentation/screens/Teacher/Classes/Widget/classes_list_section.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/class_detail_screen.dart';

class ClassesListSection extends StatelessWidget {
  final bool isLoading;

  const ClassesListSection({
    super.key,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return _buildShimmerList(context);
    }

    final classes = _getDummyClasses();

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: classes.length,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final classData = classes[index];
        return _ClassCard(
          classData: classData,
          onTap: () => _onClassTap(context, classData),
        );
      },
    );
  }

  Widget _buildShimmerList(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 4,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        return _buildShimmerClassCard(context);
      },
    );
  }

  Widget _buildShimmerClassCard(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor, // ✅ dynamic instead of Colors.white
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  ShimmerLoader(width: 120, height: 18),
                  SizedBox(height: 4),
                  ShimmerLoader(width: 80, height: 14),
                ],
              ),
              Row(
                children: const [
                  ShimmerLoader(width: 20, height: 20),
                  SizedBox(width: 8),
                  ShimmerLoader(width: 80, height: 14),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          const ShimmerLoader(
            width: double.infinity,
            height: 50,
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
        ],
      ),
    );
  }

  void _onClassTap(BuildContext context, Map<String, dynamic> classData) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ClassDetailScreen(classData: classData),
      ),
    );
  }

  List<Map<String, dynamic>> _getDummyClasses() {
    return [
      {
        'id': '1',
        'name': 'Class 10A',
        'subject': 'Mathematics',
        'studentsCount': 32,
        'section': 'Section A',
        'alertType': 'attendance',
        'alertTitle': 'Pending Attendance',
        'alertSubtitle': 'Mark today\'s attendance',
        'alertColor': Colors.red,
        'alertIcon': Icons.checklist,
      },
      {
        'id': '2',
        'name': 'Class 9B',
        'subject': 'Physics',
        'studentsCount': 28,
        'section': 'Section B',
        'alertType': 'test',
        'alertTitle': 'Upcoming Test',
        'alertSubtitle': 'Chapter 5 Test on Friday',
        'alertColor': Colors.blue,
        'alertIcon': Icons.quiz,
      },
      {
        'id': '3',
        'name': 'Class 10A',
        'subject': 'Chemistry',
        'studentsCount': 32,
        'section': 'Section A',
        'alertType': null,
        'alertTitle': null,
        'alertSubtitle': null,
        'alertColor': null,
        'alertIcon': null,
      },
      {
        'id': '4',
        'name': 'Class 8C',
        'subject': 'General Science',
        'studentsCount': 35,
        'section': 'Section C',
        'alertType': 'assignments',
        'alertTitle': 'Assignments Graded',
        'alertSubtitle': 'All submissions have been graded',
        'alertColor': Colors.green,
        'alertIcon': Icons.assignment_turned_in,
      },
    ];
  }
}

class _ClassCard extends StatelessWidget {
  final Map<String, dynamic> classData;
  final VoidCallback? onTap;

  const _ClassCard({
    required this.classData,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasAlert = classData['alertType'] != null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.dividerColor),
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
            // Header Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Class Info
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      classData['name'],
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.textTheme.titleMedium?.color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      classData['subject'],
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color
                            ?.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),

                // Student Count
                Row(
                  children: [
                    Icon(
                      Icons.group,
                      size: 20,
                      color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${classData['studentsCount']} Students',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: theme.textTheme.bodySmall?.color
                            ?.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // Alert Section
            if (hasAlert) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (classData['alertColor'] as Color).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      classData['alertIcon'],
                      color: classData['alertColor'],
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            classData['alertTitle'],
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: _getAlertTextColor(
                                  classData['alertColor']),
                            ),
                          ),
                          Text(
                            classData['alertSubtitle'],
                            style: TextStyle(
                              fontSize: 12,
                              color: (classData['alertColor'] as Color)
                                  .withOpacity(0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: classData['alertColor'],
                      size: 20,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getAlertTextColor(Color alertColor) {
    if (alertColor == Colors.red) return const Color(0xFF7F1D1D);
    if (alertColor == Colors.blue) return const Color(0xFF1E3A8A);
    if (alertColor == Colors.green) return const Color(0xFF14532D);
    return alertColor;
  }
}
