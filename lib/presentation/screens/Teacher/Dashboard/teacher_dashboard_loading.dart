import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/announcements_section.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/teacher_assignment_overview_section.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/recent_assignments_section.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/teacher_bottom_navigation.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/teacher_header.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/teacher_today_schedule_section.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/Widget/upcoming_classes_section.dart';
import 'package:school_system/presentation/viewmodels/announcement_viewmodel.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';
import 'package:school_system/presentation/widgets/common/Setting/settings_screen.dart';
import 'package:school_system/routes/app_routes.dart'; // Add this import

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  int _selectedIndex = 0;
  int _dashboardRefreshRevision = 0;

  Future<void> _refreshDashboard() async {
    setState(() => _dashboardRefreshRevision++);
    await context.read<AnnouncementViewModel>().loadRecentAnnouncements();
  }

  void _navigateToSettings(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsScreen(
          onThemeChanged: (themeMode) {
            // Handle theme change if needed
          },
        ),
      ),
    );
  }

  void _showNotifications(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Consumer<AnnouncementViewModel>(
          builder: (context, viewModel, child) {
            final announcements = viewModel.recentAnnouncements
                .where((item) =>
                    item.audience.toLowerCase() == 'all' ||
                    item.audience.toLowerCase() == 'teachers')
                .toList();

            return SizedBox(
              height: MediaQuery.of(context).size.height * 0.65,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Text(
                      'School announcements',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  Expanded(
                    child: viewModel.isLoadingRecentAnnouncements &&
                            announcements.isEmpty
                        ? const Center(child: CircularProgressIndicator())
                        : viewModel.recentAnnouncementsError != null &&
                                announcements.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text(
                                        'Unable to load announcements.',
                                        textAlign: TextAlign.center,
                                      ),
                                      TextButton.icon(
                                        onPressed: viewModel.loadRecentAnnouncements,
                                        icon: const Icon(Icons.refresh),
                                        label: const Text('Retry'),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : announcements.isEmpty
                                ? const Center(
                                    child: Text(
                                      'No announcements for teachers right now.',
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: announcements.length,
                                    separatorBuilder: (_, __) =>
                                        const Divider(height: 1),
                                    itemBuilder: (context, index) {
                                      final announcement = announcements[index];
                                      return ListTile(
                                        leading: Icon(
                                          announcement.isUrgent
                                              ? Icons.priority_high
                                              : Icons.campaign_outlined,
                                          color: announcement.isUrgent
                                              ? Theme.of(context).colorScheme.error
                                              : Theme.of(context).colorScheme.primary,
                                        ),
                                        title: Text(announcement.title),
                                        subtitle: Text(
                                          '${announcement.authorName.isEmpty ? 'School Administration' : announcement.authorName} · ${announcement.timeAgo}',
                                        ),
                                        onTap: () {
                                          showDialog<void>(
                                            context: context,
                                            builder: (dialogContext) => AlertDialog(
                                              title: Text(announcement.title),
                                              content: SingleChildScrollView(
                                                child: Text(announcement.message),
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(dialogContext),
                                                  child: const Text('Close'),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      );
                                    },
                                  ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _onBottomNavTap(int index) {
    setState(() {
      _selectedIndex = index;
    });

    // Handle navigation based on index
    switch (index) {
      case 0:
      // Already on home - do nothing
        break;
      case 1:
      // Navigate to classes
        Navigator.pushNamed(context, AppRoutes.teacherClasses);
        break;
      case 2:
      // Navigate to assignments
        Navigator.pushNamed(context, AppRoutes.teacherAssignments);
        break;
      case 3:
      // Navigate to announcements
        Navigator.pushNamed(context, AppRoutes.teacherAnnouncements);
        break;
    }
  }


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Consumer<AuthViewModel>(
        builder: (context, authVM, child) {
          if (authVM.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!authVM.isAuthenticated) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.lock_outline, size: 40),
                    const SizedBox(height: 12),
                    const Text(
                      'Your session has ended. Please sign in again.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context)
                          .pushNamedAndRemoveUntil(AppRoutes.login, (route) => false),
                      icon: const Icon(Icons.login),
                      label: const Text('Sign in'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (authVM.userData == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 40),
                    const SizedBox(height: 12),
                    const Text(
                      'We could not load your teacher profile. Check your connection and try again.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: authVM.retryProfileLoad,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry profile'),
                    ),
                  ],
                ),
              ),
            );
          }

          return Column(
            children: [
              // Custom Header
              TeacherHeader(
                userName: authVM.userData?.fullName ?? 'Teacher',
                userAvatar: authVM.userData?.fullName ?? 'T',
                onNotificationTap: () => _showNotifications(context),
                onSettingsTap: () => _navigateToSettings(context),
              ),

              // Main Content
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refreshDashboard,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Live counts derived from this teacher's active assignments.
                        TeacherAssignmentOverviewSection(
                          teacherId: authVM.userData?.uid,
                          refreshRevision: _dashboardRefreshRevision,
                        ),
                        const SizedBox(height: 24),

                        // Today's live periods, scoped to the authenticated teacher.
                        TeacherTodayScheduleSection(
                          teacherId: authVM.userData?.uid,
                          refreshRevision: _dashboardRefreshRevision,
                        ),
                        const SizedBox(height: 24),

                        // Teacher's live timetable shortcut
                        TeacherTimetableShortcut(
                          onTap: () => Navigator.pushNamed(
                            context,
                            AppRoutes.teacherTimetable,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Recent assessment records for this teacher.
                        RecentAssignmentsSection(
                          teacherId: authVM.userData?.uid,
                          refreshRevision: _dashboardRefreshRevision,
                        ),
                        const SizedBox(height: 24),

                        const AnnouncementsSection(),

                        // Add bottom padding for navigation bar.
                        const SizedBox(height: 80),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),

      // Bottom Navigation
      bottomNavigationBar: TeacherBottomNavigation(
        selectedIndex: _selectedIndex,
        onTap: _onBottomNavTap,
      ),
    );
  }
}