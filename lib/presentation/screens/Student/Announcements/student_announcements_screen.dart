import 'package:flutter/material.dart';
import 'package:school_system/data/models/announcement_model.dart';
import 'package:school_system/data/repositories/announcement_repository.dart';

/// Read-only announcements visible to the signed-in student.
class StudentAnnouncementsScreen extends StatefulWidget {
  const StudentAnnouncementsScreen({
    super.key,
    this.loadAnnouncements,
  });

  final Future<List<AnnouncementModel>> Function()? loadAnnouncements;

  @override
  State<StudentAnnouncementsScreen> createState() =>
      _StudentAnnouncementsScreenState();
}

class _StudentAnnouncementsScreenState
    extends State<StudentAnnouncementsScreen> {
  late Future<List<AnnouncementModel>> _announcements;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<List<AnnouncementModel>> _fetchAnnouncements({
    bool forceRefresh = false,
  }) {
    if (widget.loadAnnouncements != null) {
      return widget.loadAnnouncements!.call();
    }
    return AnnouncementRepository().getRecentAnnouncements(
      limit: 50,
      audience: 'students',
      forceRefresh: forceRefresh,
    );
  }

  void _load() {
    _announcements = _fetchAnnouncements();
  }

  Future<void> _refresh() async {
    final next = _fetchAnnouncements(forceRefresh: true);
    setState(() {
      _announcements = next;
    });
    try {
      await next;
    } catch (_) {
      // FutureBuilder renders the load error; keep pull-to-refresh non-throwing.
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('School Announcements')),
      body: FutureBuilder<List<AnnouncementModel>>(
        future: _announcements,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _state(
              context,
              icon: Icons.cloud_off_outlined,
              title: 'Announcements could not be loaded',
              message: 'Check your connection and try again.',
              action: OutlinedButton.icon(
                onPressed: () => setState(() {
                  _announcements = _fetchAnnouncements(forceRefresh: true);
                }),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data!;
          if (items.isEmpty) {
            return _state(
              context,
              icon: Icons.campaign_outlined,
              title: 'No announcements yet',
              message:
                  'Announcements for students and the whole school will appear here.',
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = items[index];
                return Card(
                  margin: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: item.isUrgent
                          ? Colors.red.withOpacity(0.35)
                          : theme.dividerColor,
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: Icon(
                      item.isUrgent
                          ? Icons.priority_high
                          : Icons.campaign_outlined,
                      color: item.isUrgent
                          ? Colors.red
                          : theme.colorScheme.primary,
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: item.isUrgent ? Colors.red : null,
                            ),
                          ),
                        ),
                        if (item.isUrgent)
                          const Chip(
                            label: Text('URGENT'),
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.message),
                          const SizedBox(height: 10),
                          Text(
                            'Posted by ${item.authorName.isEmpty ? 'School administration' : item.authorName}',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _formatDate(item.createdAt),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _state(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String message,
    Widget? action,
  }) {
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 110),
          Icon(icon, size: 52, color: theme.disabledColor),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          if (action != null) ...[
            const SizedBox(height: 20),
            Center(child: action),
          ],
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';
  }
}
