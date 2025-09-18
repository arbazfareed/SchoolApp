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
        // Enhanced debugging
        print("=== AuthWrapper Debug Info ===");
        print("isLoading: ${authVM.isLoading}");
        print("isAuthenticated: ${authVM.isAuthenticated}");
        print("userRole: '${authVM.userRole}'");
        print("userData: ${authVM.userData}");
        print("user email: ${authVM.userData?.email}");
        print("user uid: ${authVM.userData?.uid}");
        print("==============================");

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

        // Navigate based on authentication state and role
        if (authVM.isAuthenticated) {
          if (authVM.userData == null) {
            print("User authenticated but userData is null");
            return const Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Loading user data...'),
                  ],
                ),
              ),
            );
          }

          // Get role and normalize it
          final role = authVM.userRole?.toLowerCase()?.trim() ?? '';
          final uid = authVM.userData?.uid ?? '';
          print("Normalized role: '$role'");
          print("User UID: '$uid'");

          // Special handling for admin user
          if (uid == 'admin_user' || role == 'admin') {
            print("Navigating to AdminDashboard");
            return const AdminDashboard();
          }

          // Role-based navigation with proper dashboard screens
          switch (role) {
            case 'student':
              print("Navigating to StudentDashboard");
              return const StudentDashboard(); // Changed from StudentDashboardLoading

            case 'teacher':
              print("Navigating to TeacherDashboard");
              return const TeacherDashboard(); // Changed from TeacherDashboardLoading

            case 'admin':
              print("Navigating to AdminDashboard (from role switch)");
              return const AdminDashboard();

            default:
              print("Unknown role '$role', showing error screen");
              return Scaffold(
                body: Center(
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
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () => authVM.signOut(),
                        child: const Text('Sign Out'),
                      ),
                    ],
                  ),
                ),
              );
          }
        } else {
          print("User not authenticated, showing LoginScreen");
          return const LoginScreen();
        }
      },
    );
  }
}