// lib/routes/route_generator.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/screens/Admin/Announcements/announcements_management_screen.dart';
import 'package:school_system/presentation/screens/Admin/Reports/AttandanceReport/attendance_report.dart';
import 'package:school_system/presentation/screens/Admin/Reports/absence_follow_up_screen.dart';
import 'package:school_system/presentation/screens/Admin/Reports/StudentsReport/Student_Reports.dart';
import 'package:school_system/presentation/screens/Admin/student_management/Student_List/student_list_screen.dart' as admin_student_management;

// Auth & Core
import 'package:school_system/presentation/screens/Splash/splash_screen.dart';
import 'package:school_system/presentation/screens/Auth/login_screen.dart';
import 'package:school_system/presentation/screens/Auth/signup_screen.dart';
import 'package:school_system/presentation/screens/Dashboard/dashboard_screen.dart';
import 'package:school_system/presentation/screens/Teacher/Announcements/teacher_announcements_screen.dart';
import 'package:school_system/presentation/screens/Teacher/Timetable/teacher_timetable_screen.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/teacher_attendance_screen.dart';
import 'package:school_system/presentation/widgets/common/Setting/settings_screen.dart';
import 'package:school_system/presentation/widgets/common/auth_wrapper.dart';

// Dashboards
import 'package:school_system/presentation/screens/Student/Dashboard/student_dashboard_loading.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/teacher_dashboard_loading.dart';

// Teacher Classes - NEW IMPORTS
import 'package:school_system/presentation/screens/Teacher/Classes/teacher_classes_screen.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/class_detail_screen.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/student_list_screen.dart';
import 'package:school_system/presentation/screens/Teacher/Classes/student_detail_screen.dart';

// ✅ Teacher Assignments - NEW
import 'package:school_system/presentation/screens/Teacher/Assignments/teacher_assignments_screen.dart';
import 'package:school_system/presentation/screens/Teacher/Assignments/teacher_homework_screen.dart';

// Admin: Student & Teacher - Updated with Firebase Integration
import 'package:school_system/presentation/screens/Admin/student_management/admin_student_record_screen.dart';
import 'package:school_system/presentation/screens/Admin/AssignTeacher/assign_teacher_screen.dart';
import 'package:school_system/presentation/screens/Admin/Teachers/admin_teacher_directory_screen.dart';
import 'package:school_system/presentation/screens/Admin/Teachers/admin_teacher_profile_details_screen.dart';
import 'package:school_system/presentation/screens/Admin/Teachers/admin_create_teacher_account_screen.dart';

// Admin: Class Management
import 'package:school_system/presentation/screens/Admin/Class_Management/admin_manage_classes_screen.dart';
import 'package:school_system/presentation/screens/Admin/Courses/admin_courses_screen.dart';
import 'package:school_system/presentation/screens/Admin/Courses/admin_enrollment_assignment_screen.dart';
import 'package:school_system/presentation/screens/Admin/Class_Management/classes/manage_sections_screen.dart';
import 'package:school_system/presentation/screens/Admin/Class_Management/classes/class_schedule_screen.dart';

// Admin: Reports
import 'package:school_system/presentation/screens/Admin/Reports/reports_screen.dart';

// Student Screens
import 'package:school_system/presentation/screens/Student/Marks/student_marks_screen.dart';
import 'package:school_system/presentation/screens/Student/Timetable/student_timetable_screen.dart';
import 'package:school_system/presentation/screens/Student/Attendance/student_attendance_screen.dart';
import 'package:school_system/presentation/screens/Student/Profile/student_profile_screen.dart';

import 'app_routes.dart';

class RouteGenerator {
  static Route<dynamic> generateRoute(
      RouteSettings settings,
      Function(ThemeMode) onThemeChanged,
      ) {
    print("🧭 RouteGenerator: Navigating to ${settings.name}");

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
        // Guard direct dashboard-route requests with the auth/profile role check.
        return MaterialPageRoute(builder: (_) => const AuthWrapper());
      case AppRoutes.studentDashboard:
        return MaterialPageRoute(builder: (_) => const StudentDashboard());
      case AppRoutes.teacherDashboard:
        return MaterialPageRoute(builder: (_) => const TeacherDashboard());

    // Teacher Classes Routes - NEW
      case AppRoutes.teacherClasses:
        return MaterialPageRoute(builder: (_) => const TeacherClassesScreen());

      case AppRoutes.teacherClassDetail:
        final classData = settings.arguments as Map<String, dynamic>?;
        if (classData == null) {
          return _errorRoute('Class data is required');
        }
        return MaterialPageRoute(
          builder: (_) => ClassDetailScreen(classData: classData),
        );

      case AppRoutes.teacherStudentList:
        final args = settings.arguments as Map<String, dynamic>?;
        if (args == null || args['classData'] == null) {
          return _errorRoute('Class data is required');
        }
        return MaterialPageRoute(
          builder: (_) => StudentListScreen(classData: args['classData']),
        );

      case AppRoutes.teacherStudentDetail:
        final args = settings.arguments as Map<String, dynamic>?;
        if (args == null ||
            args['studentData'] == null ||
            args['classData'] == null) {
          return _errorRoute('Student and class data are required');
        }
        return MaterialPageRoute(
          builder: (_) => StudentDetailScreen(
            studentData: args['studentData'],
            classData: args['classData'],
          ),
        );

    // ✅ Teacher Assignments
      case AppRoutes.teacherAssignments:
        return MaterialPageRoute(
          builder: (_) => const TeacherAssignmentsScreen(),
        );
      case AppRoutes.teacherHomework:
        return MaterialPageRoute(
          builder: (_) => const TeacherHomeworkScreen(),
        );

    // Student Routes
      case AppRoutes.studentMarks:
        return MaterialPageRoute(builder: (_) => const StudentMarksScreen());
      case AppRoutes.studentAttendance:
        return MaterialPageRoute(builder: (_) => const StudentAttendanceScreen());
      case AppRoutes.studentProfile:
        return MaterialPageRoute(
          builder: (_) => StudentProfileScreen(onThemeChanged: onThemeChanged),
        );
      case AppRoutes.studentTimetable:
        return MaterialPageRoute(builder: (_) => const StudentTimetableScreen());

      case AppRoutes.teacherAttendance:
        final classData = settings.arguments;
        if (classData is! Map<String, dynamic> ||
            (classData['courseId'] ?? '').toString().trim().isEmpty ||
            (classData['class'] ?? classData['className'] ?? '').toString().trim().isEmpty ||
            (classData['section'] ?? '').toString().trim().isEmpty) {
          return _errorRoute(
            'Valid course, class and section details are required to take attendance.',
            settings: settings,
          );
        }
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => TeacherAttendanceScreen(classData: classData),
        );

      case AppRoutes.teacherTimetable:
        return MaterialPageRoute(builder: (_) => const TeacherTimetableScreen());

      case AppRoutes.teacherAnnouncements:
        return MaterialPageRoute(
          builder: (_) => const TeacherAnnouncementsScreen(),
        );

    // Admin: Student Management
      case AppRoutes.manageStudents:
        return MaterialPageRoute(
            builder: (_) => const admin_student_management.StudentListScreen());
      case AppRoutes.addStudent:
        return MaterialPageRoute(builder: (_) => const AdminStudentRecordScreen());
      case AppRoutes.editStudent:
        final studentId = settings.arguments as String?;
        return MaterialPageRoute(
            builder: (_) => AdminStudentRecordScreen(studentId: studentId));

    // Admin: Teacher Directory and Assignment
      case AppRoutes.createTeacherAccount:
        return MaterialPageRoute(builder: (_) => const AdminCreateTeacherAccountScreen());
      case AppRoutes.manageTeachers:
        return MaterialPageRoute(builder: (_) => const AdminTeacherDirectoryScreen());
      case AppRoutes.teacherProfileDetails:
        final teacherDocumentId = settings.arguments as String?;
        if (teacherDocumentId == null || teacherDocumentId.trim().isEmpty) {
          return _errorRoute('Teacher profile ID is required');
        }
        return MaterialPageRoute(
          builder: (_) => AdminTeacherProfileDetailsScreen(
            teacherDocumentId: teacherDocumentId,
          ),
        );
      case AppRoutes.assignTeacher:
        return MaterialPageRoute(builder: (_) => const AssignTeacherScreen());

    // Admin: Class Management
      case AppRoutes.manageCourses:
        return MaterialPageRoute(builder: (_) => const AdminCoursesScreen());
      case AppRoutes.manageEnrollments:
        return MaterialPageRoute(builder: (_) => const AdminEnrollmentAssignmentScreen());

      case AppRoutes.manageClasses:
        return MaterialPageRoute(builder: (_) => const AdminManageClassesScreen());
      case AppRoutes.manageSections:
        return MaterialPageRoute(builder: (_) => const ManageSectionsScreen());
      case AppRoutes.classSchedule:
        return MaterialPageRoute(builder: (_) => const ClassScheduleScreen());

    // Admin: Announcements
      case AppRoutes.manageAnnouncements:
        return MaterialPageRoute(
            builder: (_) => const AnnouncementsManagementScreen());

    // Reports & Settings
      case AppRoutes.reports:
        return MaterialPageRoute(builder: (_) => const ReportsScreen());
      case AppRoutes.attendanceReport:
        return MaterialPageRoute(builder: (_) => const AttendanceReportScreen());
      case AppRoutes.absenceFollowUp:
        return MaterialPageRoute(builder: (_) => const AdminAbsenceFollowUpScreen());
      case AppRoutes.studentReport:
        return MaterialPageRoute(builder: (_) => const StudentReportScreen());
      case AppRoutes.settings:
        return MaterialPageRoute(
          builder: (_) => SettingsScreen(onThemeChanged: onThemeChanged),
        );


    // Unknown Route
      default:
        return _errorRoute("Unknown route: ${settings.name}");
    }
  }

  static MaterialPageRoute _errorRoute(
    String message, {RouteSettings? settings}) {
    return MaterialPageRoute(
      settings: settings,
      builder: (context) => Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              const Text(
                "Route Error",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                message,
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
