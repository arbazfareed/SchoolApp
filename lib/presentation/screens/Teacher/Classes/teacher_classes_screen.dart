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
  int _selectedIndex = 1;
  bool _isSearchActive = false;
  String _searchQuery = '';

  void _toggleSearch() {
    setState(() {
      _isSearchActive = !_isSearchActive;
      if (!_isSearchActive) _searchQuery = '';
    });
  }

  void _onBottomNavTap(int index) {
    setState(() => _selectedIndex = index);
    switch (index) {
      case 0:
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.teacherDashboard,
          (route) => false,
        );
        break;
      case 1:
        Navigator.pushReplacementNamed(context, AppRoutes.teacherClasses);
        break;
      case 2:
        Navigator.pushReplacementNamed(context, AppRoutes.teacherAssignments);
        break;
      case 3:
        Navigator.pushReplacementNamed(context, AppRoutes.teacherAnnouncements);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          TeacherClassesHeader(
            isSearchActive: _isSearchActive,
            searchQuery: _searchQuery,
            onSearchTap: _toggleSearch,
            onSearchChanged: (value) => setState(() => _searchQuery = value),
          ),
          Expanded(
            child: ClassesListSection(searchQuery: _searchQuery),
          ),
        ],
      ),
      bottomNavigationBar: TeacherBottomNavigation(
        selectedIndex: _selectedIndex,
        onTap: _onBottomNavTap,
      ),
    );
  }
}
