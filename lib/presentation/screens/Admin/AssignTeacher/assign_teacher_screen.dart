import 'package:flutter/material.dart';
import '../Courses/admin_enrollment_assignment_screen.dart';

/// Legacy route kept for compatibility; use the live, registry-backed
/// assignment and enrollment workflow rather than the former mock dropdowns.
class AssignTeacherScreen extends StatelessWidget {
  const AssignTeacherScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AdminEnrollmentAssignmentScreen();
  }
}
