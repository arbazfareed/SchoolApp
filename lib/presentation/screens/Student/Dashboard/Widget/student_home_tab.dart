import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/data/repositories/course_repository.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';
import 'package:school_system/presentation/widgets/common/Setting/settings_screen.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';
import 'package:school_system/presentation/screens/Student/Marks/student_marks_screen.dart';
import 'package:school_system/presentation/screens/Student/Attendance/student_attendance_screen.dart';
import 'package:school_system/presentation/screens/Student/Timetable/student_timetable_screen.dart';
import 'package:school_system/presentation/screens/Student/Assignments/student_homework_screen.dart';
import 'package:school_system/presentation/screens/Student/Announcements/student_announcements_screen.dart';

class StudentHomeTab extends StatelessWidget {
  final Function(ThemeMode)? onThemeChanged;

  const StudentHomeTab({super.key, this.onThemeChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Consumer<AuthViewModel>(
        builder: (context, authVM, child) {
          final user = authVM.userData;
          if (user == null) return _buildLoadingState(theme);

          return Column(
            children: [
              Container(
                padding: const EdgeInsets.only(
                  left: 16, right: 16, top: 12, bottom: 12,
                ),
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  border: Border(
                    bottom: BorderSide(
                      color: theme.dividerColor.withOpacity(0.3),
                    ),
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SizedBox(width: 48),
                      Text(
                        'Dashboard',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.settings_rounded),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SettingsScreen(
                              onThemeChanged: onThemeChanged,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProfileSection(user, theme),
                      const SizedBox(height: 20),
                      StudentEnrolledCoursesSection(authUid: user.uid),
                      const SizedBox(height: 24),
                      Text(
                        'Student services',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      StudentDashboardFeatureLinks(
                        onAttendanceTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const StudentAttendanceScreen(),
                          ),
                        ),
                        onMarksTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const StudentMarksScreen(),
                          ),
                        ),
                        onTimetableTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const StudentTimetableScreen(),
                          ),
                        ),
                        onHomeworkTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StudentHomeworkScreen(authUid: user.uid),
                          ),
                        ),
                        onAnnouncementsTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const StudentAnnouncementsScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLoadingState(ThemeData theme) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                ShimmerLoader(width: 40, height: 40),
                ShimmerLoader(width: 120, height: 24),
                ShimmerLoader(width: 40, height: 40),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                const ShimmerLoader(
                  width: 80,
                  height: 80,
                  borderRadius: BorderRadius.all(Radius.circular(40)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      ShimmerLoader(width: 150, height: 20),
                      SizedBox(height: 8),
                      ShimmerLoader(width: 200, height: 16),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const ShimmerLoader(width: double.infinity, height: 88),
            const SizedBox(height: 12),
            const ShimmerLoader(width: double.infinity, height: 88),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileSection(user, ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return Row(
      children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: colorScheme.primary.withOpacity(0.2),
          child: Text(
            user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : 'U',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.fullName,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                user.email ?? 'N/A',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'STUDENT',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onTertiaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Shows only active enrollments whose course placement is still valid.
/// CourseRepository performs the server-authorized course read; stale active
/// enrollment records are omitted instead of being shown as broken course cards.
class StudentEnrolledCoursesSection extends StatelessWidget {
  const StudentEnrolledCoursesSection({super.key, required this.authUid});

  final String authUid;

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'My enrolled courses',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: db.collection('student_auth_links').doc(authUid).snapshots(),
          builder: (context, linkSnapshot) {
            if (linkSnapshot.hasError) {
              return const Text('Could not load your student account link. Check your connection and retry.');
            }
            if (!linkSnapshot.hasData) {
              return const LinearProgressIndicator();
            }
            final studentId =
                (linkSnapshot.data?.data()?['studentId'] ?? '').toString().trim();
            if (studentId.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Your school student record has not been linked yet. Contact the school administrator.',
                  ),
                ),
              );
            }
            return StreamBuilder<List<Map<String, dynamic>>>(
              stream: CourseRepository().watchStudentEnrollments(studentId),
              builder: (context, coursesSnapshot) {
                if (coursesSnapshot.hasError) {
                  return const Text(
                    'Could not load your enrolled courses. Check your connection and retry.',
                  );
                }
                if (!coursesSnapshot.hasData) {
                  return const LinearProgressIndicator();
                }
                final courses = coursesSnapshot.data!;
                if (courses.isEmpty) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'No currently available courses are linked to your student record.',
                      ),
                    ),
                  );
                }
                return Column(
                  children: courses.map((enrollment) {
                    final course = enrollment['course'];
                    final courseName = course is Map
                        ? (course['name'] ?? '').toString().trim()
                        : '';
                    final courseId = (enrollment['courseId'] ?? '').toString();
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.menu_book_outlined),
                        ),
                        title: Text(
                          courseName.isNotEmpty
                              ? courseName
                              : 'Course information unavailable',
                        ),
                        subtitle: Text(
                          'ID: $courseId • ${enrollment['class'] ?? ''} / Section ${enrollment['section'] ?? ''}',
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

/// Navigation to existing, authenticated student features. This deliberately
/// contains no sample grades, attendance percentages, assignments or events.
class StudentDashboardFeatureLinks extends StatelessWidget {
  const StudentDashboardFeatureLinks({
    super.key,
    required this.onAttendanceTap,
    required this.onMarksTap,
    required this.onTimetableTap,
    required this.onHomeworkTap,
    required this.onAnnouncementsTap,
  });

  final VoidCallback onAttendanceTap;
  final VoidCallback onMarksTap;
  final VoidCallback onTimetableTap;
  final VoidCallback onHomeworkTap;
  final VoidCallback onAnnouncementsTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _featureTile(
          context,
          icon: Icons.calendar_today_outlined,
          title: 'My Attendance',
          subtitle: 'View your recorded attendance and absence history',
          onTap: onAttendanceTap,
        ),
        _featureTile(
          context,
          icon: Icons.grade_outlined,
          title: 'Marks & Performance',
          subtitle: 'View marks published by your teachers',
          onTap: onMarksTap,
        ),
        _featureTile(
          context,
          icon: Icons.calendar_month_outlined,
          title: 'My Weekly Timetable',
          subtitle: 'View your class periods, subjects and room details',
          onTap: onTimetableTap,
        ),
        _featureTile(
          context,
          icon: Icons.menu_book_outlined,
          title: 'My Homework',
          subtitle: 'View and submit homework published for your class',
          onTap: onHomeworkTap,
        ),
        _featureTile(
          context,
          icon: Icons.campaign_outlined,
          title: 'School Announcements',
          subtitle: 'Read important notices for students and the whole school',
          onTap: onAnnouncementsTap,
        ),
      ],
    );
  }

  Widget _featureTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(child: Icon(icon)),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
