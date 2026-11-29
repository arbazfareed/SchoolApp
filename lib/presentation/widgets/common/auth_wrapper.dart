// lib/presentation/widgets/common/auth_wrapper.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/presentation/screens/Student/Dashboard/student_dashboard_loading.dart';
import 'package:school_system/presentation/screens/Teacher/Dashboard/teacher_dashboard_loading.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../screens/Auth/login_screen.dart';
import '../../screens/Dashboard/dashboard_screen.dart';
import '../../screens/Admin/Dashboard/admin_dashboard.dart';

/// Wrapper that decides which screen to show based on auth state
/// Performance optimized - only rebuilds when auth state changes
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthViewModel>(
      builder: (context, authVM, child) {
        // Show loading during auth state checks
        if (authVM.isLoading) {
          print("Showing loading screen");
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading...'),
                ],
              ),
            ),
          );
        }

        // Check authentication status first - FIXED LOGIC
        if (!authVM.isAuthenticated) {
          print("User not authenticated, showing LoginScreen");
          return const LoginScreen();
        }

        // User is authenticated, check for user data
        if (authVM.userData == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Account verification')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 56),
                    const SizedBox(height: 16),
                    const Text(
                      'We could not verify your account profile. Please sign out and contact your school administrator if the problem continues.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: authVM.isLoading ? null : () => authVM.signOut(),
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // Navigate based on user role
        final role = authVM.userRole?.toLowerCase()?.trim() ?? '';
        final uid = authVM.userData?.uid ?? '';
        print("Normalized role: '$role'");
        print("User UID: '$uid'");

        // Role-based navigation
        switch (role) {
          case 'admin':
            print("Navigating to AdminDashboard");
            return const AdminDashboard();

          case 'student':
            print("Navigating to StudentDashboard");
            return const StudentDashboard();

          case 'teacher':
            print("Navigating to TeacherDashboard");
            return const TeacherDashboard();

          default:
            print("Unknown role '$role', showing error screen");
            return Scaffold(
              appBar: AppBar(
                title: const Text('Role Error'),
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Unknown User Role',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Role: "${authVM.userRole}"',
                        style: const TextStyle(color: Colors.grey),
                      ),
                      Text(
                        'UID: "${authVM.userData?.uid}"',
                        style: const TextStyle(color: Colors.grey),
                      ),
                      Text(
                        'Email: "${authVM.userData?.email}"',
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Please contact system administrator or try logging in again.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          ElevatedButton(
                            onPressed: () async {
                              await authVM.signOut();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Sign Out'),
                          ),
                          ElevatedButton(
                            onPressed: () {
                              // Refresh the auth state
                              authVM.clearError();
                            },
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
        }
      },
    );
  }
}