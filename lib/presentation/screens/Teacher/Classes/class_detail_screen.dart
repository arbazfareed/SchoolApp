// lib/presentation/screens/Teacher/Classes/class_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/class_detail_header.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/class_action_cards.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/student_list_screen.dart';

class ClassDetailScreen extends StatefulWidget {
  final Map<String, dynamic> classData;

  const ClassDetailScreen({
    super.key,
    required this.classData,
  });

  @override
  State<ClassDetailScreen> createState() => _ClassDetailScreenState();
}

class _ClassDetailScreenState extends State<ClassDetailScreen> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Simulate loading time for shimmer effect
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    });
  }

  void _onBackPressed() {
    Navigator.pop(context);
  }

  void _onActionTap(String actionType) {
    switch (actionType) {
      case 'attendance':
        _navigateToAttendance();
        break;
      case 'marks':
        _navigateToMarks();
        break;
      case 'assignments':
        _navigateToAssignments();
        break;
      case 'students':
        _navigateToStudentList();
        break;
    }
  }

  void _navigateToAttendance() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Opening attendance for ${widget.classData['name']}'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _navigateToMarks() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Opening marks for ${widget.classData['name']}'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _navigateToAssignments() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Opening assignments for ${widget.classData['name']}'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _navigateToStudentList() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentListScreen(classData: widget.classData),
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
          ClassDetailHeader(
            classData: widget.classData,
            onBackPressed: _onBackPressed,
            isLoading: _isLoading,
          ),

          // Main Content
          Expanded(
            child: ClassActionCards(
              onActionTap: _onActionTap,
              isLoading: _isLoading,
            ),
          ),
        ],
      ),
    );
  }
}