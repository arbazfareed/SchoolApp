import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/data/models/announcement_model.dart';
import 'package:school_system/presentation/viewmodels/announcement_viewmodel.dart';
import 'package:school_system/routes/app_routes.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

/// Shows the latest active announcements from the shared Firestore-backed view model.
class AdminAnnouncementsSection extends StatefulWidget {
  const AdminAnnouncementsSection({super.key});

  @override
  State<AdminAnnouncementsSection> createState() => _AdminAnnouncementsSectionState();
}

class _AdminAnnouncementsSectionState extends State<AdminAnnouncementsSection> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AnnouncementViewModel>().loadRecentAnnouncements();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Consumer<AnnouncementViewModel>(
      builder: (context, viewModel, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Announcements',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.manageAnnouncements,
                  ),
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (viewModel.isLoading && viewModel.recentAnnouncements.isEmpty)
              _buildLoading()
            else if (viewModel.recentAnnouncements.isEmpty)
              _buildEmpty(context, viewModel)
            else
              ...viewModel.recentAnnouncements.map(
                (announcement) => _announcementCard(context, theme, announcement),
              ),
          ],
        );
      },
    );
  }

  Widget _buildLoading() {
    return Column(
      children: List.generate(
        2,
        (_) => const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: ShimmerLoader(
            width: double.infinity,
            height: 80,
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context, AnnouncementViewModel viewModel) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(.35),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Icon(Icons.campaign_outlined, size: 32),
          const SizedBox(height: 8),
          const Text('No active announcements yet'),
          const SizedBox(height: 8),
          TextButton(
            onPressed: viewModel.loadRecentAnnouncements,
            child: const Text('Refresh'),
          ),
        ],
      ),
    );
  }

  Widget _announcementCard(
    BuildContext context,
    ThemeData theme,
    AnnouncementModel announcement,
  ) {
    final accent = announcement.isUrgent ? Colors.red : theme.colorScheme.primary;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: announcement.isUrgent
              ? Colors.red.withOpacity(.35)
              : theme.dividerColor.withOpacity(.5),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showDetails(context, announcement),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                announcement.isUrgent ? Icons.priority_high : Icons.campaign_outlined,
                color: accent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      announcement.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: announcement.isUrgent ? Colors.red : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      announcement.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${announcement.audience.toUpperCase()} • ${announcement.timeAgo}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDetails(BuildContext context, AnnouncementModel announcement) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(announcement.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Audience: ${announcement.audience}'),
              if (announcement.isUrgent) ...[
                const SizedBox(height: 6),
                const Text(
                  'URGENT',
                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                ),
              ],
              const SizedBox(height: 16),
              Text(announcement.message),
              const SizedBox(height: 16),
              Text(
                'By ${announcement.authorName} • ${announcement.timeAgo}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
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
    );
  }
}
