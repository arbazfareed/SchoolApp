// lib/presentation/screens/Student/Profile/student_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';
import 'Widget/profile_header_widget.dart';
import 'Widget/profile_info_widget.dart';
import 'Widget/resources_grid_widget.dart';
import 'Widget/notification_settings_widget.dart';

class StudentProfileScreen extends StatefulWidget {
  final Function(ThemeMode)? onThemeChanged;

  const StudentProfileScreen({super.key, this.onThemeChanged});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  bool _notificationsEnabled = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Consumer<AuthViewModel>(
      builder: (context, authVM, child) {
        if (authVM.userData == null) {
          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final user = authVM.userData!;

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          body: Column(
            children: [
              // Header with settings icon
              ProfileHeaderWidget(
                title: 'Profile',
                onNotificationPressed: () => _showNotificationSettings(context),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // Profile Section
                      ProfileInfoWidget(user: user),
                      const SizedBox(height: 32),

                      // Resources Section
                      const ResourcesGridWidget(),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showNotificationSettings(BuildContext context) {
    NotificationSettingsWidget.show( // error line
      context,
      initialValue: _notificationsEnabled,
      onChanged: (value) {
        setState(() {
          _notificationsEnabled = value;
        });
      },
    );
  }
}