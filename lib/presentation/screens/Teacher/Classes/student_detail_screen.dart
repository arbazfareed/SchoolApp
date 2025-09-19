// lib/presentation/screens/Teacher/Classes/student_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/student_detail_header.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/student_info_sections.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/student_action_buttons.dart';

class StudentDetailScreen extends StatefulWidget {
  final Map<String, dynamic> studentData;
  final Map<String, dynamic> classData;

  const StudentDetailScreen({
    super.key,
    required this.studentData,
    required this.classData,
  });

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Simulate loading time for shimmer effect
    Future.delayed(const Duration(milliseconds: 600), () {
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

  void _onCallPressed() {
    final phone = widget.studentData['contact']['phone'];
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Calling $phone'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _onMessagePressed() {
    final studentName = widget.studentData['name'];
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Opening message to $studentName\'s parent'),
        duration: const Duration(seconds: 2),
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
          StudentDetailHeader(
            onBackPressed: _onBackPressed,
            isLoading: _isLoading,
          ),

          // Main Content
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Student Info Sections
                  StudentInfoSections(
                    studentData: widget.studentData,
                    isLoading: _isLoading,
                  ),
                ],
              ),
            ),
          ),

          // Action Buttons
          StudentActionButtons(
            onCallPressed: _onCallPressed,
            onMessagePressed: _onMessagePressed,
            isLoading: _isLoading,
          ),
        ],
      ),
    );
  }
}