import 'package:flutter/material.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/Widget/admin_announcements_section.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/Widget/admin_manage_section.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/Widget/admin_quick_actions.dart';
import 'package:school_system/presentation/screens/Admin/Dashboard/Widget/admin_reports_section.dart';
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/presentation/widgets/common/Setting/settings_screen.dart';
import 'package:school_system/routes/app_routes.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  void _navigateToSettings(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsScreen(onThemeChanged: (_) {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: theme.scaffoldBackgroundColor,
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('School administration',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                )),
            Text('Dashboard',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(.60),
                )),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () => _navigateToSettings(context),
            icon: Icon(Icons.settings_outlined, color: theme.colorScheme.onSurface),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DashboardWelcomeCard(accent: accent),
              const SizedBox(height: 24),
              const AdminQuickActions(),
              const SizedBox(height: 24),
              _sectionSurface(context, child: const AdminAnnouncementsSection()),
              const SizedBox(height: 20),
              _sectionSurface(context, child: const AdminManageSection()),
              const SizedBox(height: 20),
              _sectionSurface(context, child: const AdminReportsSection()),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const AdminBottomNav(
        currentRoute: AppRoutes.adminDashboard,
      ),
    );
  }

  Widget _sectionSurface(BuildContext context, {required Widget child}) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor.withOpacity(.35)),
      ),
      child: child,
    );
  }
}

class _DashboardWelcomeCard extends StatelessWidget {
  final Color accent;
  const _DashboardWelcomeCard({required this.accent});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [accent.withOpacity(.32), theme.colorScheme.surface]
              : [accent, accent.withOpacity(.78)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Welcome back, Admin 👋',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: isDark ? theme.colorScheme.onSurface : Colors.white,
                    )),
                const SizedBox(height: 8),
                Text(
                  'Manage your school, keep things organized, and take action quickly.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.4,
                    color: isDark
                        ? theme.colorScheme.onSurface.withOpacity(.85)
                        : Colors.white.withOpacity(.92),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Icon(Icons.school_rounded,
              size: 48,
              color: isDark ? accent : Colors.white.withOpacity(.92)),
        ],
      ),
    );
  }
}
