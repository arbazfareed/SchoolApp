import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';

class AdminManageClassesScreen extends StatelessWidget {
  const AdminManageClassesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final classes = [
      {
        "title": "Mathematics",
        "grade": "Grade 9 • 3 Sections",
        "icon": Icons.calculate
      },
      {
        "title": "Science",
        "grade": "Grade 10 • 2 Sections",
        "icon": Icons.science
      },
      {
        "title": "History",
        "grade": "Grade 11 • 4 Sections",
        "icon": Icons.history_edu
      },
      {
        "title": "English",
        "grade": "Grade 12 • 3 Sections",
        "icon": Icons.menu_book
      },
    ];

    return Scaffold(
      backgroundColor: theme.colorScheme.background,

      appBar: AppBar(
        backgroundColor: theme.colorScheme.background,
        elevation: 1,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: theme.colorScheme.onBackground),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Classes Management",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onBackground,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.search, color: theme.colorScheme.onBackground),
            onPressed: () {
              // TODO: Search functionality
            },
          ),
        ],
      ),

      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: classes.length,
        itemBuilder: (context, index) {
          final item = classes[index];
          return _classCard(
            context,
            title: item["title"] as String,
            grade: item["grade"] as String,
            icon: item["icon"] as IconData,
            theme: theme,
          );
        },
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // TODO: Add new class functionality
        },
        backgroundColor: theme.primaryColor,
        child: const Icon(Icons.add, size: 32),
      ),

      bottomNavigationBar: const AdminBottomNav(
        currentRoute: AppRoutes.manageClasses,
      ),
    );
  }

  Widget _classCard(
      BuildContext context, {
        required String title,
        required String grade,
        required IconData icon,
        required ThemeData theme,
      }) {
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: CircleAvatar(
              radius: 28,
              backgroundColor: theme.primaryColor.withOpacity(0.1),
              child: Icon(icon, color: theme.primaryColor, size: 28),
            ),
            title: Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: isDark ? Colors.white : theme.colorScheme.onBackground,
              ),
            ),
            subtitle: Text(
              grade,
              style: TextStyle(
                fontSize: 13,
                color: isDark
                    ? Colors.white70
                    : theme.colorScheme.onBackground.withOpacity(0.7),
              ),
            ),
            trailing: Icon(Icons.chevron_right, color: theme.hintColor),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _actionButton(
                  context,
                  icon: Icons.group_work,
                  label: "Sections",
                  onTap: () => Navigator.pushNamed(context, AppRoutes.manageSections),
                ),
                _actionButton(
                  context,
                  icon: Icons.person_add,
                  label: "Teachers",
                  onTap: () => Navigator.pushNamed(context, AppRoutes.manageTeachers),
                ),
                _actionButton(
                  context,
                  icon: Icons.calendar_month,
                  label: "Schedule",
                  onTap: () => Navigator.pushNamed(context, AppRoutes.classSchedule),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _actionButton(
      BuildContext context, {
        required IconData icon,
        required String label,
        required VoidCallback onTap,
      }) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 90,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: theme.primaryColor, size: 20),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onBackground,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
