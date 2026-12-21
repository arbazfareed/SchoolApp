import 'package:flutter/material.dart';
import 'package:school_system/routes/app_routes.dart';

class AdminBottomNav extends StatelessWidget {
  final String currentRoute;

  const AdminBottomNav({super.key, required this.currentRoute});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = [
      {"icon": Icons.home_rounded, "label": "Home", "route": AppRoutes.adminDashboard},
      {"icon": Icons.school_rounded, "label": "Students", "route": AppRoutes.manageStudents},
      {"icon": Icons.groups_rounded, "label": "Teachers", "route": AppRoutes.manageTeachers},
      {"icon": Icons.class_rounded, "label": "Classes", "route": AppRoutes.manageClasses},
      {"icon": Icons.assessment_rounded, "label": "Reports", "route": AppRoutes.reports},
    ];

    return BottomAppBar(
      color: theme.colorScheme.surface,
      elevation: 0,
      shape: const CircularNotchedRectangle(),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: items.map((item) {
            final isActive = currentRoute == item["route"];
            final color = isActive
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurfaceVariant;
            return Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  if (!isActive) {
                    Navigator.pushNamed(context, item["route"] as String);
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(item["icon"] as IconData, color: color, size: 20),
                      const SizedBox(height: 2),
                      Text(
                        item["label"] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: color,
                          fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
