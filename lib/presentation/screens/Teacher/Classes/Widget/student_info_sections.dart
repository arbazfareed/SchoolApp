// lib/presentation/screens/Teacher/Classes/Widget/student_info_sections.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

class StudentInfoSections extends StatelessWidget {
  final Map<String, dynamic> studentData;
  final bool isLoading;

  const StudentInfoSections({
    super.key,
    required this.studentData,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Student Profile Section
          _buildStudentProfile(context),
          const SizedBox(height: 24),

          // Attendance Section
          _buildAttendanceSection(context),
          const SizedBox(height: 24),

          // Marks Section
          _buildMarksSection(context),
          const SizedBox(height: 24),

          // Assignments Section
          _buildAssignmentsSection(context),
          const SizedBox(height: 24),

          // Contact Section
          _buildContactSection(context),
        ],
      ),
    );
  }

  Widget _buildStudentProfile(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        // Avatar
        if (isLoading)
          const ShimmerLoader(
            width: 128,
            height: 128,
            borderRadius: BorderRadius.all(Radius.circular(64)),
          )
        else
          Container(
            width: 128,
            height: 128,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: studentData['avatar'] == null
                  ? theme.cardColor // ✅ theme-aware background
                  : null,
              image: studentData['avatar'] != null
                  ? DecorationImage(
                image: NetworkImage(studentData['avatar']),
                fit: BoxFit.cover,
              )
                  : null,
            ),
            child: studentData['avatar'] == null
                ? Center(
              child: Text(
                _getInitials(studentData['name']),
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: theme.primaryColor,
                ),
              ),
            )
                : null,
          ),

        const SizedBox(height: 16),

        // Name and Class
        if (isLoading) ...[
          const ShimmerLoader(width: 200, height: 24),
          const SizedBox(height: 8),
          const ShimmerLoader(width: 150, height: 16),
        ] else ...[
          Text(
            studentData['name'],
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.textTheme.headlineSmall?.color,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Class 10, Section A',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.textTheme.bodyLarge?.color?.withOpacity(0.7),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAttendanceSection(BuildContext context) {
    final theme = Theme.of(context);

    return _buildSection(
      context,
      title: 'Attendance',
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor, // ✅ theme-aware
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
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (isLoading) ...[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    ShimmerLoader(width: 120, height: 16),
                    SizedBox(height: 4),
                    ShimmerLoader(width: 180, height: 14),
                  ],
                ),
              ),
              const ShimmerLoader(width: 50, height: 24),
            ] else ...[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Attendance Rate',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.textTheme.titleSmall?.color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Present: 18 days, Absent: 2 days',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${studentData['attendance']}%',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary, // ✅ use theme primary
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Placeholder methods (define them properly in your code)
  Widget _buildMarksSection(BuildContext context) => const SizedBox();
  Widget _buildAssignmentsSection(BuildContext context) => const SizedBox();
  Widget _buildContactSection(BuildContext context) => const SizedBox();

  Widget _buildSection(BuildContext context,
      {required String title, required Widget child}) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        child,
      ],
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return parts[0][0].toUpperCase() + parts[1][0].toUpperCase();
  }
}
