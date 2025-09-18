import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.background,
        elevation: 1,
        title: Text(
          'Admin Dashboard',
          style: TextStyle(
            color: theme.colorScheme.onBackground,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.menu, color: theme.colorScheme.onBackground),
          onPressed: () {},
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.settings, color: theme.colorScheme.onBackground),
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.settings);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Quick Actions
            Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onBackground,
              ),
            ),
            const SizedBox(height: 12),
            GridView(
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
                ),
                // ✅ Added "Add Teacher"
                _quickAction(
                  context,
                  title: 'Add Teacher',
                  icon: Icons.person_add_alt_1,
                  bgColor: Colors.green[400]!,
                  iconColor: Colors.white,
                  routeName: AppRoutes.assignTeacher,
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Manage Section
            Text(
              'Manage',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onBackground,
              ),
            ),
            const SizedBox(height: 12),
            _manageCard(
              title: 'Students',
              subtitle: 'View and manage student records',
              icon: Icons.school,
              bgColor: Colors.blue[400]!,
              theme: theme,
              onTap: () => Navigator.pushNamed(context, AppRoutes.manageStudents),
            ),
            _manageCard(
              title: 'Teachers',
              subtitle: 'View and manage teacher profiles',
              icon: Icons.person,
              bgColor: Colors.green[400]!,
              theme: theme,
              onTap: () => Navigator.pushNamed(context, AppRoutes.manageTeachers),
            ),
            _manageCard(
              title: 'Classes',
              subtitle: 'Manage class schedules and details',
              icon: Icons.class_,
              bgColor: Colors.purple[400]!,
              theme: theme,
              onTap: () => Navigator.pushNamed(context, AppRoutes.manageClasses),
            ),
            _manageCard(
              title: 'Subjects',
              subtitle: 'Manage subjects and their details',
              icon: Icons.book,
              bgColor: Colors.orange[400]!,
              theme: theme,
              onTap: () {},
            ),
            const SizedBox(height: 24),

            // Reports
            Text(
              'Reports',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onBackground,
              ),
            ),
            const SizedBox(height: 12),
            _manageCard(
              title: 'Generate Reports',
              subtitle: 'Attendance, grades, and more',
              icon: Icons.assessment,
              bgColor: Colors.grey[600]!,
              theme: theme,
              onTap: () => Navigator.pushNamed(context, AppRoutes.reports),
            ),
          ],
        ),
      ),

      // ✅ Reusable Bottom Navigation
      bottomNavigationBar: const AdminBottomNav(
        currentRoute: AppRoutes.adminDashboard,
      ),
    );
  }

  Widget _quickAction(
      BuildContext context, {
        required String title,
        required IconData icon,
        required Color bgColor,
        required Color iconColor,
        required String routeName,
      }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: () => Navigator.pushNamed(context, routeName),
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
            )
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: bgColor,
              child: Icon(icon, color: iconColor),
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
              ),
            ),
          ],
        ),
      ),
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
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: bgColor,
          child: Icon(icon, color: Colors.white),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : theme.colorScheme.onBackground,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            color: isDark
                ? Colors.white70
                : theme.colorScheme.onBackground.withOpacity(0.7),
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: isDark
              ? Colors.white38
              : theme.colorScheme.onBackground.withOpacity(0.5),
        ),
        onTap: onTap,
      ),
    );
  }
}
