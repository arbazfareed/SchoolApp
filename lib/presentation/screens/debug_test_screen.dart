// lib/presentation/screens/debug_test_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/auth_viewmodel.dart';

/// Debug screen to help identify authentication issues
class DebugTestScreen extends StatelessWidget {
  const DebugTestScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Debug Test Screen'),
        backgroundColor: Colors.red[100],
      ),
      body: Consumer<AuthViewModel>(
        builder: (context, authVM, child) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Authentication Debug Information',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                _buildDebugRow('Is Loading', authVM.isLoading.toString()),
                _buildDebugRow('Is Authenticated', authVM.isAuthenticated.toString()),
                _buildDebugRow('User Role', authVM.userRole ?? 'NULL'),
                _buildDebugRow('User Email', authVM.userData?.email ?? 'NULL'),
                _buildDebugRow('User Full Name', authVM.userData?.fullName ?? 'NULL'),
                _buildDebugRow('User UID', authVM.userData?.uid ?? 'NULL'),
                _buildDebugRow('User Role', authVM.userData?.role ?? 'NULL'),



                const SizedBox(height: 20),

                const Text(
                  'Full User Data:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    authVM.userData.toString(),
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                ),

                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          // Force navigate to student dashboard
                          Navigator.pushNamed(context, '/student-dashboard');
                        },
                        child: const Text('Test Student Dashboard'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          // Force navigate to admin dashboard
                          Navigator.pushNamed(context, '/dashboard');
                        },
                        child: const Text('Test Admin Dashboard'),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => authVM.signOut(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Sign Out'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDebugRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: value == 'NULL' || value == 'false'
                    ? Colors.red
                    : Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}