import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/data/models/announcement_model.dart';
import 'package:school_system/presentation/viewmodels/announcement_viewmodel.dart';

/// Read-only announcements available to the signed-in teacher.
class TeacherAnnouncementsScreen extends StatefulWidget {
  const TeacherAnnouncementsScreen({super.key});

  @override
  State<TeacherAnnouncementsScreen> createState() => _TeacherAnnouncementsScreenState();
}

class _TeacherAnnouncementsScreenState extends State<TeacherAnnouncementsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AnnouncementViewModel>().loadRecentAnnouncements(
          limit: 50,
          audience: 'teachers',
        );
      }
    });
  }

  Future<void> _refresh() {
    return context.read<AnnouncementViewModel>().loadRecentAnnouncements(
      limit: 50,
      audience: 'teachers',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('School Announcements')),
      body: Consumer<AnnouncementViewModel>(
        builder: (context, viewModel, child) {
          final announcements = viewModel.recentAnnouncements
              .where((item) =>
                  item.audience.toLowerCase() == 'all' ||
                  item.audience.toLowerCase() == 'teacher' ||
                  item.audience.toLowerCase() == 'teachers')
              .toList();

          if (viewModel.isLoadingRecentAnnouncements &&
              announcements.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (viewModel.recentAnnouncementsError != null &&
              announcements.isEmpty) {
            return _buildScrollableState(
              context,
              icon: Icons.cloud_off_outlined,
              title: 'Announcements could not be loaded',
              message: viewModel.recentAnnouncementsError!,
              actionLabel: 'Retry',
              onAction: _refresh,
            );
          }

          if (announcements.isEmpty) {
            return _buildScrollableState(
              context,
              icon: Icons.campaign_outlined,
              title: 'No announcements yet',
              message: 'New school announcements for teachers will appear here.',
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: announcements.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _buildAnnouncementCard(
                context,
                theme,
                announcements[index],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildScrollableState(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String message,
    String? actionLabel,
    Future<void> Function()? onAction,
  }) {
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 100),
          Icon(icon, size: 52, color: theme.disabledColor),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 20),
            Center(
              child: OutlinedButton(
                onPressed: onAction,
                child: Text(actionLabel),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnnouncementCard(
    BuildContext context,
    ThemeData theme,
    AnnouncementModel announcement,
  ) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: announcement.isUrgent
              ? Colors.red.withOpacity(0.35)
              : theme.dividerColor,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _showAnnouncementDetails(context, announcement),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    announcement.isUrgent
                        ? Icons.priority_high
                        : Icons.campaign_outlined,
                    color: announcement.isUrgent
                        ? Colors.red
                        : theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      announcement.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: announcement.isUrgent ? Colors.red : null,
                      ),
                    ),
                  ),
                  if (announcement.isUrgent)
                    const Chip(
                      label: Text('URGENT'),
                      visualDensity: VisualDensity.compact,
                      labelStyle: TextStyle(
                        color: Colors.red,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      backgroundColor: Color(0x1AFF0000),
                      side: BorderSide.none,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                announcement.message,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      announcement.authorName.isEmpty
                          ? 'School administration'
                          : announcement.authorName,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.hintColor,
                      ),
                    ),
                  ),
                  Text(
                    _formatDate(announcement.createdAt),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.hintColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAnnouncementDetails(
    BuildContext context,
    AnnouncementModel announcement,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(
              announcement.isUrgent
                  ? Icons.priority_high
                  : Icons.campaign_outlined,
              color: announcement.isUrgent ? Colors.red : null,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(announcement.title)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (announcement.isUrgent) ...[
                const Text('URGENT',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    )),
                const SizedBox(height: 8),
              ],
              Text(announcement.message),
              const SizedBox(height: 16),
              Text(
                'Posted by ${announcement.authorName.isEmpty ? 'School administration' : announcement.authorName}',
                style: Theme.of(dialogContext).textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              Text(
                _formatDate(announcement.createdAt),
                style: Theme.of(dialogContext).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day/$month/${local.year}';
  }
}
