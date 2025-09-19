// lib/presentation/widgets/Admin/Dashboard/admin_announcements_section.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

class AdminAnnouncementsSection extends StatelessWidget {
  final bool isLoading;

  const AdminAnnouncementsSection({
    super.key,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (isLoading)
              const ShimmerLoader(width: 150, height: 24)
            else
              Text(
                'Recent Announcements',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onBackground,
                ),
              ),
            if (!isLoading)
              TextButton.icon(
                onPressed: () => _showAllAnnouncements(context),
                icon: const Icon(Icons.visibility, size: 18),
                label: const Text('View All'),
                style: TextButton.styleFrom(
                  foregroundColor: theme.primaryColor,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Announcements List
        if (isLoading)
          _buildShimmerList()
        else
          _buildAnnouncementsList(context, theme),
      ],
    );
  }

  Widget _buildShimmerList() {
    return Column(
      children: List.generate(2, (index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: const ShimmerLoader(
            width: double.infinity,
            height: 80,
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        );
      }),
    );
  }

  Widget _buildAnnouncementsList(BuildContext context, ThemeData theme) {
    final announcements = _getDummyAnnouncements();

    return Column(
      children: announcements.map((announcement) {
        return _announcementCard(
          context: context,
          theme: theme,
          title: announcement['title']!,
          audience: announcement['audience']!,
          time: announcement['time']!,
          message: announcement['message']!,
          isUrgent: announcement['isUrgent'] as bool,
        );
      }).toList(),
    );
  }

  Widget _announcementCard({
    required BuildContext context,
    required ThemeData theme,
    required String title,
    required String audience,
    required String time,
    required String message,
    required bool isUrgent,
  }) {
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _showAnnouncementDetails(
          context,
          title,
          audience,
          time,
          message,
          isUrgent,
        ),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isUrgent ? Colors.red.withOpacity(0.3) : theme.dividerColor,
              width: isUrgent ? 1.5 : 0.5,
            ),
            boxShadow: [
              BoxShadow(
                color: isDark ? Colors.black45 : Colors.black12,
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isUrgent
                      ? Colors.red.withOpacity(0.1)
                      : theme.primaryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isUrgent ? Icons.priority_high : Icons.campaign_outlined,
                  color: isUrgent ? Colors.red : theme.primaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: isUrgent ? Colors.red : null,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _getAudienceColor(audience).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            audience,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: _getAudienceColor(audience),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      time,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color?.withOpacity(0.5),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              // Action Menu
              PopupMenuButton(
                icon: Icon(
                  Icons.more_vert,
                  color: theme.textTheme.bodySmall?.color?.withOpacity(0.5),
                ),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit, size: 18, color: theme.primaryColor),
                        const SizedBox(width: 8),
                        const Text('Edit'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        const Icon(Icons.delete, size: 18, color: Colors.red),
                        const SizedBox(width: 8),
                        const Text('Delete'),
                      ],
                    ),
                  ),
                ],
                onSelected: (value) => _handleAnnouncementAction(
                  context,
                  value.toString(),
                  title,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getAudienceColor(String audience) {
    switch (audience.toLowerCase()) {
      case 'students':
        return Colors.blue;
      case 'teachers':
        return Colors.green;
      case 'parents':
        return Colors.orange;
      default:
        return Colors.purple;
    }
  }

  void _showAllAnnouncements(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const _AllAnnouncementsScreen(),
      ),
    );
  }

  void _showAnnouncementDetails(
      BuildContext context,
      String title,
      String audience,
      String time,
      String message,
      bool isUrgent,
      ) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final theme = Theme.of(context);
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(
                isUrgent ? Icons.priority_high : Icons.campaign_outlined,
                color: isUrgent ? Colors.red : theme.primaryColor,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(title)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _getAudienceColor(audience).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'For: $audience',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _getAudienceColor(audience),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    time,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                message,
                style: const TextStyle(fontSize: 14),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void _handleAnnouncementAction(
      BuildContext context,
      String action,
      String title,
      ) {
    switch (action) {
      case 'edit':
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Edit "$title" announcement'),
            duration: const Duration(seconds: 2),
          ),
        );
        break;
      case 'delete':
        _showDeleteConfirmation(context, title);
        break;
    }
  }

  void _showDeleteConfirmation(BuildContext context, String title) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Announcement'),
          content: Text('Are you sure you want to delete "$title"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Deleted "$title"'),
                    backgroundColor: Colors.red,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  List<Map<String, dynamic>> _getDummyAnnouncements() {
    return [
      {
        'title': 'School Holiday Notice',
        'audience': 'All',
        'time': '2 hours ago',
        'message': 'School will remain closed tomorrow due to weather conditions. Online classes will be conducted as scheduled.',
        'isUrgent': true,
      },
      {
        'title': 'Parent-Teacher Meeting',
        'audience': 'Parents',
        'time': '1 day ago',
        'message': 'Annual parent-teacher meeting scheduled for next week. Please check your email for detailed schedule.',
        'isUrgent': false,
      },
    ];
  }
}

// Simple All Announcements Screen
class _AllAnnouncementsScreen extends StatelessWidget {
  const _AllAnnouncementsScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Announcements'),
        backgroundColor: theme.scaffoldBackgroundColor,
      ),
      body: const Center(
        child: Text('All announcements will be displayed here'),
      ),
    );
  }
}