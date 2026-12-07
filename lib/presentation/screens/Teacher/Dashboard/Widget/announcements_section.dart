import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/data/models/announcement_model.dart';
import 'package:school_system/presentation/viewmodels/announcement_viewmodel.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

class AnnouncementsSection extends StatelessWidget {
  final bool isLoading;

  const AnnouncementsSection({
    super.key,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Consumer<AnnouncementViewModel>(
      builder: (context, viewModel, child) {
        final announcements = viewModel.recentAnnouncements
            .where((item) =>
                item.audience.toLowerCase() == 'all' ||
                item.audience.toLowerCase() == 'teachers')
            .take(3)
            .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'School Announcements',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (isLoading || viewModel.isLoadingRecentAnnouncements)
              const ShimmerLoader(
                width: double.infinity,
                height: 88,
                borderRadius: BorderRadius.all(Radius.circular(12)),
              )
            else if (viewModel.recentAnnouncementsError != null)
              _stateCard(
                context,
                icon: Icons.cloud_off_outlined,
                message: viewModel.recentAnnouncementsError!,
                action: TextButton.icon(
                  onPressed: viewModel.loadRecentAnnouncements,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              )
            else if (announcements.isEmpty)
              _stateCard(
                context,
                icon: Icons.campaign_outlined,
                message: 'No announcements for teachers right now.',
              )
            else
              ...announcements.map((announcement) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _announcementCard(context, announcement),
                  )),
          ],
        );
      },
    );
  }

  Widget _stateCard(
    BuildContext context, {
    required IconData icon,
    required String message,
    Widget? action,
  }) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: theme.colorScheme.secondary),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
            if (action != null) action,
          ],
        ),
      ),
    );
  }

  Widget _announcementCard(
    BuildContext context,
    AnnouncementModel announcement,
  ) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: announcement.isUrgent
              ? theme.colorScheme.errorContainer
              : theme.colorScheme.primaryContainer,
          child: Icon(
            announcement.isUrgent ? Icons.priority_high : Icons.campaign_outlined,
            color: announcement.isUrgent
                ? theme.colorScheme.onErrorContainer
                : theme.colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(
          announcement.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${announcement.authorName.isEmpty ? 'School Administration' : announcement.authorName} · ${announcement.timeAgo}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: announcement.isUrgent
            ? const Icon(Icons.error_outline, color: Colors.red)
            : const Icon(Icons.chevron_right),
        onTap: () => showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(announcement.title),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(announcement.message),
                  const SizedBox(height: 16),
                  Text(
                    'Posted by ${announcement.authorName.isEmpty ? 'School Administration' : announcement.authorName}',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(announcement.timeAgo, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
