// lib/presentation/screens/Admin/Dashboard/admin_dashboard_enhanced.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/Widget/admin_announcements_section.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/Widget/admin_manage_section.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/Widget/admin_quick_actions.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/Widget/admin_reports_section.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/presentation/widgets/common/Setting/settings_screen.dart';
import 'package:school_system/routes/app_routes.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Simulate loading time for shimmer effect
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    });
  }

  void _navigateToSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsScreen(
          onThemeChanged: (themeMode) {
            // Handle theme change if needed
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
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
            onPressed: _navigateToSettings,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Quick Actions
            AdminQuickActions(isLoading: _isLoading),
            const SizedBox(height: 24),

            // Announcements Section (NEW)
            AdminAnnouncementsSection(isLoading: _isLoading),
            const SizedBox(height: 24),

            // Manage Section
            AdminManageSection(isLoading: _isLoading),
            const SizedBox(height: 24),

            // Reports Section
            AdminReportsSection(isLoading: _isLoading),

            // Add bottom padding for navigation bar
            const SizedBox(height: 80),
          ],
        ),
      ),

      // Reusable Bottom Navigation
      bottomNavigationBar: const AdminBottomNav(
        currentRoute: AppRoutes.adminDashboard,
      ),
    );
  }
}