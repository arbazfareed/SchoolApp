import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';
import 'package:school_system/presentation/widgets/common/Setting/settings_screen.dart';
import 'package:school_system/presentation/widgets/common/user_info_card.dart';
// existing settings screen

class TeacherDashboard extends StatelessWidget {
  const TeacherDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.background,
        elevation: 1,
        title: Text(
          'Dashboard',
          style: TextStyle(
              color: theme.colorScheme.onBackground,
              fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: Icon(Icons.menu, color: theme.colorScheme.onBackground),
          onPressed: () {},
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.settings, color: theme.colorScheme.onBackground),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: Consumer<AuthViewModel>(
        builder: (context, authVM, child) {
          if (authVM.userData == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Quick Actions
                Text(
                  'Quick Actions',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onBackground),
                ),
                const SizedBox(height: 12),
                GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1,
                  ),
                  children: [
                    _quickAction(
                      context,
                      title: 'Mark Attendance',
                      icon: Icons.checklist,
                      bgColor: Colors.blue[100]!,
                      iconColor: Colors.blue,
                    ),
                    _quickAction(
                      context,
                      title: 'Add Marks',
                      icon: Icons.edit_note,
                      bgColor: Colors.green[100]!,
                      iconColor: Colors.green,
                    ),
                    _quickAction(
                      context,
                      title: 'Upload Homework',
                      icon: Icons.upload_file,
                      bgColor: Colors.purple[100]!,
                      iconColor: Colors.purple,
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // My Classes
                Text(
                  'My Classes',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onBackground),
                ),
                const SizedBox(height: 12),
                Column(
                  children: [
                    _classCard(
                      subject: 'Mathematics',
                      grade: 'Grade 10 - Section A',
                      icon: Icons.calculate,
                      bgColor: Colors.red[100]!,
                      iconColor: Colors.red,
                    ),
                    _classCard(
                      subject: 'Physics',
                      grade: 'Grade 11 - Section B',
                      icon: Icons.science,
                      bgColor: Colors.indigo[100]!,
                      iconColor: Colors.indigo,
                    ),
                    _classCard(
                      subject: 'Chemistry',
                      grade: 'Grade 12 - Section C',
                      icon: Icons.biotech,
                      bgColor: Colors.yellow[100]!,
                      iconColor: Colors.yellow[700]!,
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: _buildBottomNavigation(context),
    );
  }

  Widget _quickAction(BuildContext context,
      {required String title,
        required IconData icon,
        required Color bgColor,
        required Color iconColor}) {
    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 2)],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              backgroundColor: bgColor,
              radius: 24,
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _classCard(
      {required String subject,
        required String grade,
        required IconData icon,
        required Color bgColor,
        required Color iconColor}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: bgColor,
          child: Icon(icon, color: iconColor),
        ),
        title: Text(subject, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(grade, style: TextStyle(color: Colors.grey[600])),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: () {},
      ),
    );
  }

  Widget _buildBottomNavigation(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: theme.dividerColor)),
        color: theme.colorScheme.surface,
      ),
      height: 60,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _bottomNavItem(Icons.home, 'Home', true, theme),
          _bottomNavItem(Icons.school, 'Classes', false, theme),
          _bottomNavItem(Icons.assignment, 'Assignments', false, theme),
          _bottomNavItem(Icons.person, 'Profile', false, theme),
        ],
      ),
    );
  }

  Widget _bottomNavItem(IconData icon, String label, bool active, ThemeData theme) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: active ? theme.colorScheme.primary : theme.disabledColor),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(
                fontSize: 10,
                color: active ? theme.colorScheme.primary : theme.disabledColor)),
      ],
    );
  }
}
