// lib/presentation/screens/Dashboard/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/common/user_info_card.dart';
import '../../widgets/dashboard/role_based_menu.dart';

/// Main dashboard screen after successful authentication
/// Shows role-based content and user information
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('School Dashboard'),
        elevation: 0,
        actions: [
          PopupMenuButton(
            icon: const Icon(Icons.more_vert),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'logout',
                child: const Row(
                  children: [
                    Icon(Icons.logout, size: 20),
                    SizedBox(width: 8),
                    Text('Logout'),
                  ],
                ),
                onTap: () => _handleLogout(context),
              ),
            ],
          ),
        ],
      ),
      body: Consumer<AuthViewModel>(
        builder: (context, authVM, child) {
          final userData = authVM.userData; // Fixed: changed from authVM.user to authVM.userData
          final role = authVM.userRole;

          if (userData == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Welcome message
                Text(
                  'Welcome back!',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Have a productive day at school',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 20),

                // User info card
                UserInfoCard(
                  user: userData, // Fixed: pass userData instead of user
                  role: role ?? 'Unknown',
                ),
                const SizedBox(height: 24),

                // Role-based menu
                Text(
                  'Quick Actions',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                RoleBasedMenu(role: role ?? 'student'),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    // Small delay to allow popup to close
    await Future.delayed(const Duration(milliseconds: 100));

    if (context.mounted) {
      final authVM = context.read<AuthViewModel>();
      await authVM.signOut();
    }
  }
}