import 'package:flutter/material.dart';
import 'package:school_system/routes/app_routes.dart';

class AdminBottomNav extends StatelessWidget {
  final String currentRoute;

  const AdminBottomNav({super.key, required this.currentRoute});

  @override
  Widget build(BuildContext context) {
    final items = [
      {"icon": Icons.home, "label": "Home", "route": AppRoutes.adminDashboard},
      {"icon": Icons.school, "label": "Students", "route": AppRoutes.manageStudents},
      // Opens the teacher directory; assignment management remains in Manage.
      {"icon": Icons.group, "label": "Teachers", "route": AppRoutes.manageTeachers},
      {"icon": Icons.class_, "label": "Classes", "route": AppRoutes.manageClasses},
      {"icon": Icons.assessment, "label": "Reports", "route": AppRoutes.reports},
    ];

    final theme = Theme.of(context);

    return BottomAppBar(
      elevation: 1,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: items.map((item) {
          final isActive = currentRoute == item["route"];
          return InkWell(
            onTap: () {
              if (!isActive) {
                // Keep the previous admin screen on the route stack so
                // Android/system Back returns to the screen the admin left.
                Navigator.pushNamed(context, item["route"] as String);
              }
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(item["icon"] as IconData,
                    color: isActive ? Colors.blue : theme.disabledColor),
                Text(
                  item["label"] as String,
                  style: TextStyle(
                    fontSize: 10,
                    color: isActive ? Colors.blue : theme.disabledColor,
                  ),
                ),
                const SizedBox(height: 4),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
