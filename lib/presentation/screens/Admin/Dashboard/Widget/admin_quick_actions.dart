// lib/presentation/screens/Admin/Dashboard/Widget/admin_quick_actions.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';
import 'package:school_system/routes/app_routes.dart';

class AdminQuickActions extends StatelessWidget {
  final bool isLoading;

  const AdminQuickActions({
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
          const ShimmerLoader(width: 120, height: 24)
        else
          Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onBackground,
            ),
          ),
        const SizedBox(height: 12),

        // Actions Grid
        if (isLoading)
          _buildShimmerGrid()
        else
          _buildActionsGrid(context, theme),
      ],
    );
  }

  Widget _buildShimmerGrid() {
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 3.5,
      ),
      children: List.generate(4, (index) {
        return const ShimmerLoader(
          width: double.infinity,
          height: 60,
          borderRadius: BorderRadius.all(Radius.circular(16)),
        );
      }),
    );
  }

  Widget _buildActionsGrid(BuildContext context, ThemeData theme) {
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 3.5,
      ),
      children: [
        _quickAction(
          context,
          title: 'Add Student',
          icon: Icons.person_add,
          bgColor: Colors.blue[400]!,
          iconColor: Colors.white,
          routeName: AppRoutes.manageStudents,
          theme: theme,
        ),
        _quickAction(
          context,
          title: 'Add Teacher',
          icon: Icons.person_add_alt_1,
          bgColor: Colors.green[400]!,
          iconColor: Colors.white,
          routeName: AppRoutes.assignTeacher,
          theme: theme,
        ),
        _quickAction(
          context,
          title: 'Manage Announcements',
          icon: Icons.campaign,
          bgColor: Colors.orange[400]!,
          iconColor: Colors.white,
          routeName: AppRoutes.manageAnnouncements, // Updated to use the new route
          theme: theme,
        ),
        _quickAction(
          context,
          title: 'Generate Report',
          icon: Icons.assessment,
          bgColor: Colors.purple[400]!,
          iconColor: Colors.white,
          routeName: AppRoutes.reports,
          theme: theme,
        ),
      ],
    );
  }

  Widget _quickAction(
      BuildContext context, {
        required String title,
        required IconData icon,
        required Color bgColor,
        required Color iconColor,
        required String routeName,
        required ThemeData theme,
      }) {
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: () {
        Navigator.pushNamed(context, routeName);
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black45 : Colors.black12,
              blurRadius: 2,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: bgColor,
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : Colors.black87,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}