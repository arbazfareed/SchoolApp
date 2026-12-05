import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/admin_dashboard_identity.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/admin_dashboard_overview.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/admin_dashboard_class_students.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/admin_dashboard_daily_attendance.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/admin_dashboard_teacher_assignments.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/admin_dashboard_student_attendance_statistics.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/Widget/admin_announcements_section.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/Widget/admin_manage_section.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/Widget/admin_quick_actions.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/Widget/admin_reports_section.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/presentation/widgets/common/Setting/settings_screen.dart';
import 'package:school_system/routes/app_routes.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final ValueNotifier<int> _refreshSignal = ValueNotifier<int>(0);

  void _navigateToSettings(BuildContext context) => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(onThemeChanged: (_) {})));

  void _refreshDashboard() => _refreshSignal.value++;

  @override
  void dispose() {
    _refreshSignal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(elevation: 0, scrolledUnderElevation: 0, backgroundColor: theme.scaffoldBackgroundColor, titleSpacing: 20,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('School administration', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          Text('Dashboard', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withOpacity(.60))),
        ]),
        actions: [
          IconButton(tooltip: 'Refresh dashboard data', onPressed: _refreshDashboard, icon: const Icon(Icons.refresh)),
          IconButton(tooltip: 'Settings', onPressed: () => _navigateToSettings(context), icon: Icon(Icons.settings_outlined, color: theme.colorScheme.onSurface)),
          const SizedBox(width: 8),
        ]),
      body: SafeArea(top: false, child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16,12,16,28),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _DashboardWelcomeCard(accent: accent), const SizedBox(height: 20),
          AdminDashboardOverview(refreshSignal: _refreshSignal), const SizedBox(height: 24),
          AdminDashboardClassStudents(refreshSignal: _refreshSignal), const SizedBox(height: 24),
          AdminDashboardTeacherAssignments(refreshSignal: _refreshSignal), const SizedBox(height: 24),
          AdminDashboardDailyAttendance(refreshSignal: _refreshSignal), const SizedBox(height: 24),
          AdminDashboardStudentAttendanceStatistics(refreshSignal: _refreshSignal), const SizedBox(height: 24),
          const AdminQuickActions(), const SizedBox(height: 24),
          _sectionSurface(context, child: const AdminAnnouncementsSection()), const SizedBox(height: 20),
          _sectionSurface(context, child: const AdminManageSection()), const SizedBox(height: 20),
          _sectionSurface(context, child: const AdminReportsSection()), const SizedBox(height: 20),
        ]))),
      bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.adminDashboard),
    );
  }
  Widget _sectionSurface(BuildContext context, {required Widget child}) {
    final theme = Theme.of(context);
    return Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: theme.colorScheme.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: theme.dividerColor.withOpacity(.35))), child: child);
  }
}

class _DashboardWelcomeCard extends StatelessWidget {
  final Color accent;
  const _DashboardWelcomeCard({required this.accent});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Consumer<AuthViewModel>(builder: (context, vm, _) {
      final user = vm.userData;
      final uid = vm.authenticatedUid;
      final email = vm.authenticatedEmail;
      final identityVerified = user != null && AdminDashboardIdentity.isVerifiedAdmin(
        authenticatedUid: uid,
        authenticatedEmail: email,
        profileUid: user.uid,
        profileEmail: user.email,
        profileRole: user.role,
      );
      final admin = identityVerified;
      final name = user?.fullName.trim().isNotEmpty == true ? user!.fullName : 'Admin';
      final foreground = dark ? theme.colorScheme.onSurface : Colors.white;
      return Container(width: double.infinity, padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(gradient: LinearGradient(colors: dark ? [accent.withOpacity(.32), theme.colorScheme.surface] : [accent, accent.withOpacity(.78)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(24)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(admin ? 'Welcome back, $name 👋' : 'Admin dashboard', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: foreground))), Icon(Icons.school_rounded, size: 42, color: foreground)]),
          const SizedBox(height: 8),
          Text('Manage your school, keep things organized, and take action quickly.', style: theme.textTheme.bodyMedium?.copyWith(height: 1.4, color: foreground.withOpacity(.9))),
          const SizedBox(height: 14),
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: foreground.withOpacity(.12), borderRadius: BorderRadius.circular(12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Admin account identity', style: theme.textTheme.labelLarge?.copyWith(color: foreground, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6), SelectableText('UID: ${identityVerified ? uid : 'Unverified'}', style: theme.textTheme.bodySmall?.copyWith(color: foreground, fontFamily: 'monospace')),
              const SizedBox(height: 4),
              Text('Email: ${identityVerified ? email : 'Unverified'}', style: theme.textTheme.bodySmall?.copyWith(color: foreground)),
              const SizedBox(height: 4),
              Text(identityVerified ? 'Authenticated admin profile verified' : 'Admin profile identity could not be verified', style: theme.textTheme.bodySmall?.copyWith(color: foreground)),
            ])),
        ]));
    });
  }
}
