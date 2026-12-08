import 'package:flutter/material.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/class_detail_header.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/Widget/class_action_cards.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/student_list_screen.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/teacher_attendance_screen.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/teacher_class_attendance_report_screen.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/teacher_class_assessment_report_screen.dart';
import 'package:school_system/presentation/screens/Teacher/Marks/teacher_marks_screen.dart';

class ClassDetailScreen extends StatelessWidget {
  final Map<String, dynamic> classData;

  const ClassDetailScreen({super.key, required this.classData});

  void _onActionTap(BuildContext context, String type) {
    switch (type) {
      case 'attendance':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TeacherAttendanceScreen(classData: classData),
          ),
        );
        break;
      case 'attendance_report':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TeacherClassAttendanceReportScreen(classData: classData),
          ),
        );
        break;
      case 'assessment_report':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TeacherClassAssessmentReportScreen(classData: classData),
          ),
        );
        break;
      case 'marks':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TeacherMarksScreen(classData: classData),
          ),
        );
        break;
      case 'students':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StudentListScreen(classData: classData),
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
      body: Column(
        children: [
          ClassDetailHeader(
            classData: classData,
            onBackPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: ClassActionCards(
              onActionTap: (type) => _onActionTap(context, type),
            ),
          ),
        ],
      ),
    );
  }
}
