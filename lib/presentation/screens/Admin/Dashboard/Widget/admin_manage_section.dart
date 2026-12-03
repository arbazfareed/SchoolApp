// lib/presentation/widgets/Admin/Dashboard/admin_manage_section.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';
import 'package:school_system/routes/app_routes.dart';

class AdminManageSection extends StatelessWidget {
  final bool isLoading;

  const AdminManageSection({
    super.key,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isLoading)
          const ShimmerLoader(width: 100, height: 24)
        else
          Text(
            'Manage',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onBackground,
            ),
          ),
        const SizedBox(height: 12),
        if (isLoading)
          _buildShimmerCards()
        else
          _buildManageCards(context, theme),
      ],
    );
  }

  Widget _buildShimmerCards() {
    return Column(
      children: List.generate(4, (index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: const ShimmerLoader(
            width: double.infinity,
            height: 72,
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        );
      }),
    );
  }

  Widget _buildManageCards(BuildContext context, ThemeData theme) {
    final manageItems = _getManageItems();

    return Column(
      children: manageItems.map((item) {
        return _manageCard(
          title: item['title']!,
          subtitle: item['subtitle']!,
          icon: item['icon'] as IconData,
          bgColor: item['bgColor'] as Color,
          theme: theme,
          onTap: () => Navigator.pushNamed(context, item['route']!),
        );
      }).toList(),
    );
  }

  Widget _manageCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color bgColor,
    required ThemeData theme,
    required VoidCallback onTap,
  }) {
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: bgColor,
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: isDark ? Colors.white : theme.colorScheme.onBackground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark
                            ? Colors.white70
                            : theme.colorScheme.onBackground.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: isDark
                    ? Colors.white38
                    : theme.colorScheme.onBackground.withOpacity(0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _getManageItems() {
    return [
      {
        'title': 'Students',
        'subtitle': 'View and manage student records',
        'icon': Icons.school,
        'bgColor': Colors.blue[400]!,
        'route': AppRoutes.manageStudents,
      },
      {
        'title': 'Create Teacher Account',
        'subtitle': 'Securely create a teacher sign-in and profile',
        'icon': Icons.person_add_alt_1,
        'bgColor': Colors.indigo,
        'route': AppRoutes.createTeacherAccount,
      },
      {
        'title': 'Absence Follow-up',
        'subtitle': 'Call families of absent students and record reasons',
        'icon': Icons.phone_callback,
        'bgColor': Colors.deepOrange,
        'route': AppRoutes.absenceFollowUp,
      },
      {
        'title': 'Teacher Directory',
        'subtitle': 'View registered teacher accounts and contact details',
        'icon': Icons.people,
        'bgColor': Colors.green[400]!,
        'route': AppRoutes.manageTeachers,
      },
      {
        'title': 'Teacher Assignments',
        'subtitle': 'Assign teachers to courses and manage teaching allocations',
        'icon': Icons.person,
        'bgColor': Colors.green[400]!,
        'route': AppRoutes.manageEnrollments,
      },
      {
        'title': 'Classes',
        'subtitle': 'Manage class schedules and details',
        'icon': Icons.class_,
        'bgColor': Colors.purple[400]!,
        'route': AppRoutes.manageClasses,
      },
      {
        'title': 'Student Enrollments',
        'subtitle': 'Enroll students in available courses',
        'icon': Icons.assignment_ind,
        'bgColor': Colors.teal,
        'route': AppRoutes.manageEnrollments,
      },
      {
        'title': 'Subjects',
        'subtitle': 'Create courses, edit details and enable or disable them',
        'icon': Icons.book,
        'bgColor': Colors.orange[400]!,
        'route': AppRoutes.manageCourses,
      },
    ];
  }
}