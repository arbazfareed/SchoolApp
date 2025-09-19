// lib/presentation/widgets/Admin/Dashboard/admin_quick_actions.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';
import 'package:school_system/routes/app_routes.dart';

class AdminQuickActions extends StatelessWidget {
  final bool isLoading;

  const AdminQuickActions({
    super.key,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Title
        if (isLoading)
          const ShimmerLoader(width: 120, height: 24)
        else
          Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onBackground,
            ),
          ),
        const SizedBox(height: 12),

        // Actions Grid
        if (isLoading)
          _buildShimmerGrid()
        else
          _buildActionsGrid(context, theme),
      ],
    );
  }

  Widget _buildShimmerGrid() {
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 3.5,
      ),
      children: List.generate(4, (index) {
        return const ShimmerLoader(
          width: double.infinity,
          height: 60,
          borderRadius: BorderRadius.all(Radius.circular(16)),
        );
      }),
    );
  }

  Widget _buildActionsGrid(BuildContext context, ThemeData theme) {
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 3.5,
      ),
      children: [
        _quickAction(
          context,
          title: 'Add Student',
          icon: Icons.person_add,
          bgColor: Colors.blue[400]!,
          iconColor: Colors.white,
          routeName: AppRoutes.manageStudents,
          theme: theme,
        ),
        _quickAction(
          context,
          title: 'Add Teacher',
          icon: Icons.person_add_alt_1,
          bgColor: Colors.green[400]!,
          iconColor: Colors.white,
          routeName: AppRoutes.assignTeacher,
          theme: theme,
        ),
        _quickAction(
          context,
          title: 'Create Announcement',
          icon: Icons.campaign,
          bgColor: Colors.orange[400]!,
          iconColor: Colors.white,
          routeName: '/create-announcement', // New route
          theme: theme,
        ),
        _quickAction(
          context,
          title: 'Generate Report',
          icon: Icons.assessment,
          bgColor: Colors.purple[400]!,
          iconColor: Colors.white,
          routeName: AppRoutes.reports,
          theme: theme,
        ),
      ],
    );
  }

  Widget _quickAction(
      BuildContext context, {
        required String title,
        required IconData icon,
        required Color bgColor,
        required Color iconColor,
        required String routeName,
        required ThemeData theme,
      }) {
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: () {
        if (routeName == '/create-announcement') {
          _showCreateAnnouncementDialog(context);
        } else {
          Navigator.pushNamed(context, routeName);
        }
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black45 : Colors.black12,
              blurRadius: 2,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: bgColor,
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : Colors.black87,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateAnnouncementDialog(BuildContext context) {
    final titleController = TextEditingController();
    final messageController = TextEditingController();
    String selectedAudience = 'All';

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            final theme = Theme.of(context);

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.campaign,
                    color: theme.primaryColor,
                  ),
                  const SizedBox(width: 8),
                  const Text('Create Announcement'),
                ],
              ),
              content: SizedBox(
                width: MediaQuery.of(context).size.width * 0.8,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Audience Selection
                    DropdownButtonFormField<String>(
                      value: selectedAudience,
                      decoration: const InputDecoration(
                        labelText: 'Audience',
                        border: OutlineInputBorder(),
                      ),
                      items: ['All', 'Students', 'Teachers', 'Parents'].map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        setState(() {
                          selectedAudience = newValue!;
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    // Title Field
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Announcement Title',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Message Field
                    TextField(
                      controller: messageController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Message',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    // Handle announcement creation
                    _createAnnouncement(
                      context: context,
                      title: titleController.text,
                      message: messageController.text,
                      audience: selectedAudience,
                    );
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Create'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _createAnnouncement({
    required BuildContext context,
    required String title,
    required String message,
    required String audience,
  }) {
    if (title.trim().isEmpty || message.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all fields'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // TODO: Implement actual announcement creation logic
    // This would typically involve saving to Firebase/database

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Announcement "$title" created for $audience'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}