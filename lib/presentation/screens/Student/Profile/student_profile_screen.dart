import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';
import 'Widget/profile_header_widget.dart';
import 'Widget/profile_info_widget.dart';

class StudentProfileScreen extends StatelessWidget {
  final Function(ThemeMode)? onThemeChanged;

  const StudentProfileScreen({super.key, this.onThemeChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Consumer<AuthViewModel>(
      builder: (context, authVM, child) {
        final user = authVM.userData;
        if (user == null) {
          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          body: Column(
            children: [
              const ProfileHeaderWidget(
                title: 'Profile',
                showNotificationAction: false,
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      ProfileInfoWidget(user: user),
                      const SizedBox(height: 24),
                      Card(
                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(Icons.email_outlined),
                              title: const Text('Email address'),
                              subtitle: Text(user.email),
                            ),
                            const Divider(height: 1),
                            ListTile(
                              leading: const Icon(Icons.verified_user_outlined),
                              title: const Text('Account type'),
                              subtitle: Text(user.role.toUpperCase()),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Class placement and learning resources are managed by your school. '
                        'They will appear here when the school connects those details to your student record.',
                        textAlign: TextAlign.center,
                      ),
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
}
