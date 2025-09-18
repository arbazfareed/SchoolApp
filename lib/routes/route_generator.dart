import 'package:flutter/material.dart';
import 'package:school_system/presentation/screens/Admin/Reports/AttandanceReport/attendance_report.dart';
import 'package:school_system/presentation/screens/Admin/Reports/StudentsReport/Student_Reports.dart';

// Auth & Core
import 'package:school_system/presentation/screens/Splash/splash_screen.dart';
import 'package:school_system/presentation/screens/Auth/login_screen.dart';
import 'package:school_system/presentation/screens/Auth/signup_screen.dart';
import 'package:school_system/presentation/screens/Dashboard/dashboard_screen.dart';
import 'package:school_system/presentation/widgets/common/Setting/settings_screen.dart';
import 'package:school_system/presentation/widgets/common/auth_wrapper.dart';

// Dashboards
import 'package:school_system/presentation/screens/Admin/Dashboard/admin_dashboard.dart';
import 'package:school_system/presentation/screens/Student/Dashboard/student_dashboard_loading.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/teacher_dashboard_loading.dart';

// Admin: Student & Teacher
import 'package:school_system/presentation/screens/Admin/student_management/admin_student_record_screen.dart';
import 'package:school_system/presentation/screens/Admin/AssignTeacher/assign_teacher_screen.dart';

// Admin: Class Management
import 'package:school_system/presentation/screens/Admin/Class_Management/admin_manage_classes_screen.dart';
import 'package:school_system/presentation/screens/Admin/Class_Management/classes/manage_sections_screen.dart';
import 'package:school_system/presentation/screens/Admin/Class_Management/classes/class_schedule_screen.dart';

// Admin: Reports
import 'package:school_system/presentation/screens/Admin/Reports/reports_screen.dart';

import 'app_routes.dart';

class RouteGenerator {
  static Route<dynamic> generateRoute(
      RouteSettings settings,
      Function(ThemeMode) onThemeChanged,
      ) {
    switch (settings.name) {
    // Core Routes
      case AppRoutes.splash:
        return MaterialPageRoute(
          builder: (_) => SplashScreen(onThemeChanged: onThemeChanged),
        );
      case AppRoutes.login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case AppRoutes.signup:
        return MaterialPageRoute(builder: (_) => const SignupScreen());
      case AppRoutes.dashboard:
        return MaterialPageRoute(builder: (_) => const DashboardScreen());
      case AppRoutes.authWrapper:
        return MaterialPageRoute(builder: (_) => const AuthWrapper());

    // Dashboards
      case AppRoutes.adminDashboard:
        return MaterialPageRoute(builder: (_) => const AdminDashboard());
      case AppRoutes.studentDashboard:
        return MaterialPageRoute(builder: (_) => const StudentDashboard());
      case AppRoutes.teacherDashboard:
        return MaterialPageRoute(builder: (_) => const TeacherDashboard());

    // Admin: Student Management
      case AppRoutes.manageStudents:
        return MaterialPageRoute(
            builder: (_) => const AdminStudentRecordScreen());

    // Admin: Teacher Assignment
      case AppRoutes.assignTeacher:
        return MaterialPageRoute(builder: (_) => const AssignTeacherScreen());

    // Admin: Class Management
      case AppRoutes.manageClasses:
        return MaterialPageRoute(
            builder: (_) => const AdminManageClassesScreen());
      case AppRoutes.manageSections:
        return MaterialPageRoute(builder: (_) => const ManageSectionsScreen());
      case AppRoutes.classSchedule:
        return MaterialPageRoute(builder: (_) => const ClassScheduleScreen());

    // Reports & Settings
      case AppRoutes.reports:
        return MaterialPageRoute(builder: (_) => const ReportsScreen());
      case AppRoutes.attendanceReport:
        return MaterialPageRoute(builder: (_) => const AttendanceReportScreen());
      case AppRoutes.studentReport:
        return MaterialPageRoute(builder: (_) => const StudentReportScreen());
      case AppRoutes.settings:
        return MaterialPageRoute(builder: (_) => const SettingsScreen());

    // Unknown Route
      default:
        return MaterialPageRoute(
          builder: (context) => Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline,
                      size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  const Text(
                    "Route not found",
                    style:
                    TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "The page '${settings.name}' does not exist.",
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => Navigator.pushNamedAndRemoveUntil(
                      context,
                      AppRoutes.authWrapper,
                          (route) => false,
                    ),
                    child: const Text("Go to Home"),
                  ),
                ],
              ),
            ),
          ),
        );
    }
  }
}
