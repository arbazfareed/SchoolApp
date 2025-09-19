// lib/presentation/screens/Teacher/Classes/teacher_classes_screen.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/classes_list_section.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/teacher_classes_header.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/teacher_bottom_navigation.dart';
import 'package:school_system/routes/app_routes.dart';

class TeacherClassesScreen extends StatefulWidget {
  const TeacherClassesScreen({super.key});

  @override
  State<TeacherClassesScreen> createState() => _TeacherClassesScreenState();
}

class _TeacherClassesScreenState extends State<TeacherClassesScreen> {
  bool _isLoading = true;
  int _selectedIndex = 1; // Classes tab is selected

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

  // In teacher_assignments_screen.dart
// Replace the existing _onBottomNavTap method with this fixed version

  void _onBottomNavTap(int index) {
    setState(() {
      _selectedIndex = index;
    });

    // Handle navigation based on index
    switch (index) {
      case 0:
      // Go back to Teacher Dashboard (reset stack)
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.teacherDashboard,
              (route) => false,
        );
        break;
      case 1:
      // Navigate to Classes
        Navigator.pushReplacementNamed(context, AppRoutes.teacherClasses);
        break;
      case 2:
      // Navigate to Assignments
        Navigator.pushReplacementNamed(context, AppRoutes.teacherAssignments);
        break;
      case 3:
      // Navigate to Announcements
        Navigator.pushReplacementNamed(context, AppRoutes.teacherAnnouncements);
        break;
    }
  }


  void _onSearchTap() {
    // Implement search functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Search functionality coming soon'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Column(
        children: [
          // Header
          TeacherClassesHeader(
            onSearchTap: _onSearchTap,
            isLoading: _isLoading,
          ),

          // Main Content
          Expanded(
            child: ClassesListSection(isLoading: _isLoading),
          ),
        ],
      ),

      // Bottom Navigation
      bottomNavigationBar: TeacherBottomNavigation(
        selectedIndex: _selectedIndex,
        onTap: _onBottomNavTap,
      ),
    );
  }
}
