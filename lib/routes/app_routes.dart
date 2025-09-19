// lib/routes/app_routes.dart
class AppRoutes {
  // Core routes
  static const String splash = '/';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String dashboard = '/dashboard';
  static const String authWrapper = '/auth-wrapper';

  // Role-based dashboards
  static const String studentDashboard = '/student-dashboard';
  static const String teacherDashboard = '/teacher-dashboard';
  static const String adminDashboard = '/admin-dashboard';

  // Student-specific routes
  static const String studentMarks = '/student-marks';
  static const String studentAttendance = '/student-attendance';
  static const String studentProfile = '/student-profile';

  // Admin management screens - Updated with Firebase integration
  static const String manageStudents = '/manage-students'; // Now shows list
  static const String addStudent = '/add-student'; // New route for adding
  static const String editStudent = '/edit-student'; // New route for editing
  static const String studentDetails = '/student-details'; // New route for details

  static const String manageTeachers = '/manage-teachers';
  static const String manageClasses = '/manage-classes';
  static const String manageSections = '/manage-sections';
  static const String classSchedule = '/class-schedule';

  // Reports & Settings
  static const String reports = '/reports';
  static const String attendanceReport = '/attendance-report';
  static const String studentReport = '/student-report';
  static const String settings = '/settings';

  // Teacher Assignment
  static const String assignTeacher = '/assign-teacher';

  // Navigation helpers for better UX
  static const String previousRoute = '/previous';
  static const String homeRoute = '/home';
}