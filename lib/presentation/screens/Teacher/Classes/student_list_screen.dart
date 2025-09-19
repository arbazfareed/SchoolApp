// lib/presentation/screens/Teacher/Classes/student_list_screen.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/student_list_header.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/student_search_bar.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/students_list_section.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/student_detail_screen.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/teacher_bottom_navigation.dart';
import 'package:school_system/routes/app_routes.dart';

class StudentListScreen extends StatefulWidget {
  final Map<String, dynamic> classData;

  const StudentListScreen({
    super.key,
    required this.classData,
  });

  @override
  State<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends State<StudentListScreen> {
  bool _isLoading = true;
  int _selectedIndex = 1; // Classes tab is selected
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _filteredStudents = [];
  List<Map<String, dynamic>> _allStudents = [];

  @override
  void initState() {
    super.initState();
    // Initialize students data
    _allStudents = _getDummyStudents();
    _filteredStudents = _allStudents;

    // Simulate loading time for shimmer effect
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    });

    // Search listener
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredStudents = _allStudents.where((student) {
        return student['name'].toLowerCase().contains(query) ||
            student['rollNo'].toLowerCase().contains(query);
      }).toList();
    });
  }

  void _onBackPressed() {
    Navigator.pop(context);
  }

  void _onStudentTap(Map<String, dynamic> studentData) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            StudentDetailScreen(
              studentData: studentData,
              classData: widget.classData,
            ),
      ),
    );
  }

  void _onBottomNavTap(int index) {
    setState(() {
      _selectedIndex = index;
    });

    // Handle navigation based on index
    switch (index) {
      case 0:
      // Navigate to Teacher Dashboard (reset stack)
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.teacherDashboard,
              (route) => false,
        );
        break;
      case 1:
      // Navigate to Classes
        Navigator.pushNamed(context, AppRoutes.teacherClasses);
        break;
      case 2:
      // Navigate to Assignments
        Navigator.pushNamed(context, AppRoutes.teacherAssignments);
        break;
      case 3:
      // Navigate to Announcements
        Navigator.pushNamed(context, AppRoutes.teacherAnnouncements);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Column(
        children: [
          // Header
          StudentListHeader(
            classData: widget.classData,
            onBackPressed: _onBackPressed,
            isLoading: _isLoading,
          ),

          // Search Bar
          StudentSearchBar(
            controller: _searchController,
            isLoading: _isLoading,
          ),

          // Students List
          Expanded(
            child: StudentsListSection(
              students: _filteredStudents,
              onStudentTap: _onStudentTap,
              isLoading: _isLoading,
            ),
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

  List<Map<String, dynamic>> _getDummyStudents() {
    return [
      {
        'id': '1',
        'name': 'Ethan Harper',
        'rollNo': '101',
        'avatar': 'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=150&h=150&fit=crop&crop=face',
        'attendance': 90,
        'subjects': {
          'Mathematics': {'marks': 85, 'total': 100},
          'Science': {'marks': 92, 'total': 100},
          'English': {'marks': 78, 'total': 100},
        },
        'assignments': [
          {'title': 'Math Assignment 1', 'status': 'submitted'},
          {'title': 'Science Project', 'status': 'pending'},
          {'title': 'English Essay', 'status': 'submitted'},
        ],
        'contact': {
          'parent': 'John Harper',
          'phone': '+1 234 567 8901',
          'email': 'john.harper@email.com',
        }
      },
      {
        'id': '2',
        'name': 'Olivia Bennett',
        'rollNo': '102',
        'avatar': 'https://images.unsplash.com/photo-1494790108755-2616b74dd2f6?w=150&h=150&fit=crop&crop=face',
        'attendance': 95,
        'subjects': {
          'Mathematics': {'marks': 92, 'total': 100},
          'Science': {'marks': 88, 'total': 100},
          'English': {'marks': 94, 'total': 100},
        },
        'assignments': [
          {'title': 'Math Assignment 1', 'status': 'submitted'},
          {'title': 'Science Project', 'status': 'submitted'},
          {'title': 'English Essay', 'status': 'submitted'},
        ],
        'contact': {
          'parent': 'Sarah Bennett',
          'phone': '+1 234 567 8902',
          'email': 'sarah.bennett@email.com',
        }
      },
      {
        'id': '3',
        'name': 'Noah Carter',
        'rollNo': '103',
        'avatar': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150&h=150&fit=crop&crop=face',
        'attendance': 88,
        'subjects': {
          'Mathematics': {'marks': 79, 'total': 100},
          'Science': {'marks': 85, 'total': 100},
          'English': {'marks': 82, 'total': 100},
        },
        'assignments': [
          {'title': 'Math Assignment 1', 'status': 'submitted'},
          {'title': 'Science Project', 'status': 'pending'},
          {'title': 'English Essay', 'status': 'pending'},
        ],
        'contact': {
          'parent': 'Michael Carter',
          'phone': '+1 234 567 8903',
          'email': 'michael.carter@email.com',
        }
      },
      {
        'id': '4',
        'name': 'Ava Mitchell',
        'rollNo': '104',
        'avatar': 'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=150&h=150&fit=crop&crop=face',
        'attendance': 92,
        'subjects': {
          'Mathematics': {'marks': 96, 'total': 100},
          'Science': {'marks': 89, 'total': 100},
          'English': {'marks': 91, 'total': 100},
        },
        'assignments': [
          {'title': 'Math Assignment 1', 'status': 'submitted'},
          {'title': 'Science Project', 'status': 'submitted'},
          {'title': 'English Essay', 'status': 'submitted'},
        ],
        'contact': {
          'parent': 'Emma Mitchell',
          'phone': '+1 234 567 8904',
          'email': 'emma.mitchell@email.com',
        }
      },
      {
        'id': '5',
        'name': 'Liam Foster',
        'rollNo': '105',
        'avatar': 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=150&h=150&fit=crop&crop=face',
        'attendance': 87,
        'subjects': {
          'Mathematics': {'marks': 73, 'total': 100},
          'Science': {'marks': 81, 'total': 100},
          'English': {'marks': 76, 'total': 100},
        },
        'assignments': [
          {'title': 'Math Assignment 1', 'status': 'pending'},
          {'title': 'Science Project', 'status': 'submitted'},
          {'title': 'English Essay', 'status': 'pending'},
        ],
        'contact': {
          'parent': 'David Foster',
          'phone': '+1 234 567 8905',
          'email': 'david.foster@email.com',
        }
      },
    ];
  }
}