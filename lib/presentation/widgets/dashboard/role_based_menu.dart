// lib/presentation/widgets/role_based_menu.dart
import 'package:flutter/material.dart';

/// Displays different menu options based on user role
/// Performance optimized with const constructors where possible
class RoleBasedMenu extends StatelessWidget {
  final String role;

  const RoleBasedMenu({
    super.key,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    final menuItems = _getMenuItemsForRole(role);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.2,
      ),
      itemCount: menuItems.length,
      itemBuilder: (context, index) {
        final item = menuItems[index];
        return _MenuItemCard(
          title: item.title,
          icon: item.icon,
          color: item.color,
          onTap: () => _handleMenuTap(context, item.title),
        );
      },
    );
  }

  /// Get menu items based on role
  List<_MenuItem> _getMenuItemsForRole(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return [
          _MenuItem('Manage Users', Icons.people, Colors.blue),
          _MenuItem('Reports', Icons.analytics, Colors.green),
          _MenuItem('Settings', Icons.settings, Colors.orange),
          _MenuItem('Announcements', Icons.campaign, Colors.purple),
        ];
      case 'teacher':
        return [
          _MenuItem('My Classes', Icons.class_, Colors.blue),
          _MenuItem('Grades', Icons.grade, Colors.green),
          _MenuItem('Attendance', Icons.fact_check, Colors.orange),
          _MenuItem('Schedule', Icons.schedule, Colors.purple),
        ];
      case 'student':
        return [
          _MenuItem('My Courses', Icons.book, Colors.blue),
          _MenuItem('Assignments', Icons.assignment, Colors.green),
          _MenuItem('Grades', Icons.bar_chart, Colors.orange),
          _MenuItem('Calendar', Icons.calendar_today, Colors.purple),
        ];
      default:
        return [
          _MenuItem('Profile', Icons.person, Colors.blue),
          _MenuItem('Settings', Icons.settings, Colors.green),
        ];
    }
  }

  void _handleMenuTap(BuildContext context, String title) {
    // TODO: Navigate to appropriate screens
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$title tapped - Feature coming soon!')),
    );
  }
}

/// Menu item card widget
class _MenuItemCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _MenuItemCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 32,
                  color: color,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Internal menu item data class
class _MenuItem {
  final String title;
  final IconData icon;
  final Color color;

  const _MenuItem(this.title, this.icon, this.color);
}