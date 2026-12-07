// lib/presentation/screens/Teacher/Dashboard/teacher_dashboard_loading.dart
// (Replace the existing _onBottomNavTap method with this updated version)

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/announcements_section.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/recent_assignments_section.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/teacher_bottom_navigation.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/teacher_header.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/upcoming_classes_section.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';
import 'package:school_system/presentation/widgets/common/Setting/settings_screen.dart';
import 'package:school_system/routes/app_routes.dart'; // Add this import

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  bool _isLoading = true;
  int _selectedIndex = 0;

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

  void _navigateToSettings(BuildContext context) {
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

  void _showNotifications(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No new notifications'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  // lib/presentation/screens/Teacher/Dashboard/teacher_dashboard_loading.dart
// Replace the existing _onBottomNavTap method with this fixed version

  void _onBottomNavTap(int index) {
    setState(() {
      _selectedIndex = index;
    });

    // Handle navigation based on index
    switch (index) {
      case 0:
      // Already on home - do nothing
        break;
      case 1:
      // Navigate to classes
        Navigator.pushNamed(context, AppRoutes.teacherClasses);
        break;
      case 2:
      // Navigate to assignments
        Navigator.pushNamed(context, AppRoutes.teacherAssignments);
        break;
      case 3:
      // Navigate to announcements
        Navigator.pushNamed(context, AppRoutes.teacherAnnouncements);
        break;
      case 4:
      // Navigate to profile or future features
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile feature coming soon'),
            duration: Duration(seconds: 2),
          ),
        );
        break;
    }
  }


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Consumer<AuthViewModel>(
        builder: (context, authVM, child) {
          if (authVM.userData == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return Column(
            children: [
              // Custom Header
              TeacherHeader(
                userName: authVM.userData?.fullName ?? 'Teacher',
                userAvatar: authVM.userData?.fullName ?? 'T',
                onNotificationTap: () => _showNotifications(context),
                onSettingsTap: () => _navigateToSettings(context),
                isLoading: _isLoading,
              ),

              // Main Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Teacher's live timetable shortcut
                      TeacherTimetableShortcut(
                        isLoading: _isLoading,
                        onTap: () => Navigator.pushNamed(context, AppRoutes.teacherTimetable),
                      ),
                      const SizedBox(height: 24),

                      // Recent Assignments Section
                      RecentAssignmentsSection(
                        isLoading: _isLoading,
                        teacherId: authVM.userData?.uid,
                      ),
                      const SizedBox(height: 24),

                      // Announcements Section
                      AnnouncementsSection(isLoading: _isLoading),

                      // Add bottom padding for navigation bar
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),

      // Bottom Navigation
      bottomNavigationBar: TeacherBottomNavigation(
        selectedIndex: _selectedIndex,
        onTap: _onBottomNavTap,
      ),
    );
  }
}