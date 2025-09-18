import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';
import 'package:school_system/presentation/widgets/common/Setting/settings_screen.dart';


class StudentDashboard extends StatelessWidget {
  final Function(ThemeMode)? onThemeChanged;

  const StudentDashboard({super.key, this.onThemeChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Consumer<AuthViewModel>(
        builder: (context, authVM, child) {
          if (authVM.userData == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final user = authVM.userData!;

          return Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                color: theme.scaffoldBackgroundColor,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: Icon(Icons.menu, size: 28, color: colorScheme.onBackground),
                      onPressed: () {},
                    ),
                    Text(
                      'Dashboard',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onBackground,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.settings, color: colorScheme.onBackground),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SettingsScreen(
                              onThemeChanged: onThemeChanged,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Profile Section
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 40,
                            backgroundColor: colorScheme.primary.withOpacity(0.2),
                            child: Text(
                              user.fullName.isNotEmpty ? user.fullName[0] : 'U',
                              style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.primary),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.fullName,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onBackground,
                                ),
                              ),
                              Text(
                                'Email: ${user.email ?? 'N/A'}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: colorScheme.onBackground.withOpacity(0.7),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Attendance Summary
                      Text(
                        'Attendance Summary',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onBackground,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                              child: _buildSummaryCard(
                                  'Present', '95%', Colors.green, theme)),
                          const SizedBox(width: 12),
                          Expanded(
                              child: _buildSummaryCard(
                                  'Absent', '5%', Colors.red, theme)),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Marks Overview
                      Text(
                        'Marks Overview',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onBackground,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Column(
                        children: [
                          _buildSubjectCard('Math', '92', 'A', theme),
                          const SizedBox(height: 8),
                          _buildSubjectCard('Science', '88', 'B+', theme),
                          const SizedBox(height: 8),
                          _buildSubjectCard('English', '95', 'A', theme),
                          const SizedBox(height: 8),
                          _buildSubjectCard('History', '85', 'B', theme),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom Navigation
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  border: Border(top: BorderSide(color: theme.dividerColor)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildBottomNavItem(Icons.home, 'Home', true, theme),
                    _buildBottomNavItem(Icons.calendar_month, 'Attendance', false, theme),
                    _buildBottomNavItem(Icons.bar_chart, 'Marks', false, theme),
                    _buildBottomNavItem(Icons.person, 'Profile', false, theme),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, Color color, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: theme.brightness == Brightness.light
                ? Colors.black12
                : Colors.black26,
            blurRadius: 4,
          )
        ],
      ),
      child: Column(
        children: [
          Text(title, style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.7))),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Widget _buildSubjectCard(String subject, String score, String grade, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: theme.brightness == Brightness.light
                ? Colors.black12
                : Colors.black26,
            blurRadius: 3,
          )
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(subject, style: TextStyle(fontWeight: FontWeight.w600, color: theme.colorScheme.onBackground)),
              const SizedBox(height: 4),
              Text('Score: $score', style: TextStyle(color: theme.colorScheme.onBackground.withOpacity(0.7))),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Text(
              grade,
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavItem(IconData icon, String label, bool isActive, ThemeData theme) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: isActive ? theme.colorScheme.primary : theme.colorScheme.onSurface.withOpacity(0.7)),
        Text(label,
            style: TextStyle(
                color: isActive ? theme.colorScheme.primary : theme.colorScheme.onSurface.withOpacity(0.7),
                fontSize: 12)),
      ],
    );
  }
}
