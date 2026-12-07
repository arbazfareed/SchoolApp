import 'package:flutter/material.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/student_detail_header.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/student_info_sections.dart';

class StudentDetailScreen extends StatelessWidget {
  final Map<String, dynamic> studentData;
  final Map<String, dynamic> classData;

  const StudentDetailScreen({
    super.key,
    required this.studentData,
    required this.classData,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            StudentDetailHeader(onBackPressed: () => Navigator.pop(context), isLoading: false),
            Expanded(
              child: SingleChildScrollView(
                child: StudentInfoSections(
                  studentData: studentData,
                  classData: classData,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
