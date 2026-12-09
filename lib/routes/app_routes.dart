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
  static const String studentTimetable = '/student-timetable';

  // Teacher-specific routes
  static const String teacherClasses = '/teacher-classes';
  static const String teacherClassDetail = '/teacher-class-detail';
  static const String teacherStudentList = '/teacher-student-list';
  static const String teacherStudentDetail = '/teacher-student-detail';
  static const String teacherAssignments = '/teacher-assignments'; // Teacher assessment records
  static const String teacherHomework = '/teacher-homework';
  static const String teacherAttendance = '/teacher-attendance';
  static const String teacherMarks = '/teacher-marks';
  static const String teacherTimetable = '/teacher-timetable';
  static const String teacherAnnouncements = '/teacher-announcements';

  // Admin management screens
  static const String manageStudents = '/manage-students'; // Shows list
  static const String addStudent = '/add-student'; // Adding new student
  static const String editStudent = '/edit-student'; // Editing student
  static const String studentDetails = '/student-details'; // Student details

  static const String manageTeachers = '/manage-teachers';
  static const String teacherProfileDetails = '/teacher-profile-details';
  static const String createTeacherAccount = '/create-teacher-account';
  static const String manageClasses = '/manage-classes';
  static const String manageCourses = '/manage-courses';
  static const String manageEnrollments = '/manage-enrollments';
  static const String manageSections = '/manage-sections';
  static const String classSchedule = '/class-schedule';

  // Reports & Settings
  static const String reports = '/reports';
  static const String attendanceReport = '/attendance-report';
  static const String absenceFollowUp = '/absence-follow-up';
  static const String studentReport = '/student-report';
  static const String settings = '/settings';

  // Teacher Assignment
  static const String assignTeacher = '/assign-teacher';

  // Announcements (Admin)
  static const String manageAnnouncements = '/manage-announcements';
  static const String createAnnouncement = '/create-announcement';
  static const String viewAnnouncements = '/view-announcements';
  static const String editAnnouncement = '/edit-announcement';

  // Navigation helpers
  static const String previousRoute = '/previous';
  static const String homeRoute = '/home';
}
