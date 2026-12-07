// lib/presentation/screens/Admin/Announcements/announcements_management_screen.dart
import 'package:school_system/presentation/widgets/Admin/Common/admin_bottom_nav.dart';
import 'package:school_system/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:school_system/data/models/announcement_model.dart';
import 'package:school_system/presentation/viewmodels/announcement_viewmodel.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';
import 'package:school_system/presentation/widgets/common/error_display.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

class AnnouncementsManagementScreen extends StatefulWidget {
  const AnnouncementsManagementScreen({super.key});

  @override
  State<AnnouncementsManagementScreen> createState() => _AnnouncementsManagementScreenState();
}

class _AnnouncementsManagementScreenState extends State<AnnouncementsManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedAudienceFilter = 'All';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AnnouncementViewModel>().loadAnnouncements();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 1,
        title: Text(
          'Manage Announcements',
          style: TextStyle(
            color: theme.colorScheme.onBackground,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.add, color: theme.colorScheme.onBackground),
            onPressed: () => _showCreateAnnouncementDialog(context),
            tooltip: 'Create Announcement',
          ),
        ],
      ),
      body: Consumer<AnnouncementViewModel>(
        builder: (context, announcementVM, child) {
          return Column(
            children: [
              // Search and Filter Section
              _buildSearchAndFilter(context, theme, announcementVM),

              // Error Display
              if (announcementVM.error != null)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ErrorDisplay(
                    error: announcementVM.error!,
                    onDismiss: () => announcementVM.clearMessages(),
                  ),
                ),

              // Success Message
              if (announcementVM.successMessage != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline, color: Colors.green, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          announcementVM.successMessage!,
                          style: const TextStyle(color: Colors.green, fontSize: 14),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => announcementVM.clearMessages(),
                        child: const Icon(Icons.close, color: Colors.green, size: 18),
                      ),
                    ],
                  ),
                ),

              // Announcements List
              Expanded(
                child: announcementVM.isLoading
                    ? _buildShimmerList()
                    : _buildAnnouncementsList(context, theme, announcementVM),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: const AdminBottomNav(currentRoute: AppRoutes.adminDashboard),
    );
  }

  Widget _buildSearchAndFilter(BuildContext context, ThemeData theme, AnnouncementViewModel announcementVM) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Search Bar
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search announcements...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: theme.scaffoldBackgroundColor,
            ),
            onChanged: (value) => setState(() {}),
          ),
          const SizedBox(height: 12),

          // Filter Row
          Row(
            children: [
              Text(
                'Filter by audience:',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButton<String>(
                  value: _selectedAudienceFilter,
                  isExpanded: true,
                  items: announcementVM.audienceOptions.map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedAudienceFilter = newValue ?? 'All';
                    });
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          child: const ShimmerLoader(
            width: double.infinity,
            height: 120,
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        );
      },
    );
  }

  Widget _buildAnnouncementsList(BuildContext context, ThemeData theme, AnnouncementViewModel announcementVM) {
    // Apply search and filter
    List<AnnouncementModel> filteredAnnouncements = announcementVM.announcements;

    // Apply search filter
    if (_searchController.text.isNotEmpty) {
      filteredAnnouncements = announcementVM.searchAnnouncements(_searchController.text);
    }

    // Apply audience filter
    if (_selectedAudienceFilter != 'All') {
      filteredAnnouncements = filteredAnnouncements.where((announcement) =>
      announcement.audience.toLowerCase() == _selectedAudienceFilter.toLowerCase() ||
          announcement.audience.toLowerCase() == 'all'
      ).toList();
    }

    if (filteredAnnouncements.isEmpty && announcementVM.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.cloud_off_outlined, size: 56, color: Colors.grey[500]),
              const SizedBox(height: 12),
              const Text(
                'Announcements could not be loaded',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Check your connection and try again. Your announcements have not been deleted.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: announcementVM.isLoading
                    ? null
                    : announcementVM.loadAnnouncements,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (filteredAnnouncements.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.campaign_outlined,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No announcements found',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create your first announcement to get started',
              style: TextStyle(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => _showCreateAnnouncementDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('Create Announcement'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filteredAnnouncements.length,
      itemBuilder: (context, index) {
        final announcement = filteredAnnouncements[index];
        return _buildAnnouncementCard(context, theme, announcement, announcementVM);
      },
    );
  }

  Widget _buildAnnouncementCard(
      BuildContext context,
      ThemeData theme,
      AnnouncementModel announcement,
      AnnouncementViewModel announcementVM,
      ) {
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: announcement.isUrgent
                ? Colors.red.withOpacity(0.3)
                : theme.dividerColor,
            width: announcement.isUrgent ? 1.5 : 0.5,
          ),
        ),
        child: InkWell(
          onTap: () => _showAnnouncementDetails(context, announcement),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row
                Row(
                  children: [
                    // Icon
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: announcement.isUrgent
                            ? Colors.red.withOpacity(0.1)
                            : theme.primaryColor.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        announcement.isUrgent ? Icons.priority_high : Icons.campaign_outlined,
                        color: announcement.isUrgent ? Colors.red : theme.primaryColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Title and Audience
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            announcement.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: announcement.isUrgent ? Colors.red : null,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _getAudienceColor(announcement.audience).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  announcement.audience.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: _getAudienceColor(announcement.audience),
                                  ),
                                ),
                              ),
                              if (announcement.isUrgent) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Text(
                                    'URGENT',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red,
                                    ),
                                  ),
                                ),
                              ],
                            ],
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
                          child: const Row(
                            children: [
                              Icon(Icons.delete, size: 18, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Delete'),
                            ],
                          ),
                        ),
                      ],
                      onSelected: (value) => _handleAnnouncementAction(
                        context,
                        value.toString(),
                        announcement,
                        announcementVM,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Message Preview
                Text(
                  announcement.message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.textTheme.bodyMedium?.color?.withOpacity(0.8),
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),

                // Footer
                Row(
                  children: [
                    Text(
                      'By ${announcement.authorName}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      announcement.timeAgo,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ],
            ),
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

  void _showCreateAnnouncementDialog(BuildContext context) {
    final announcementVM = context.read<AnnouncementViewModel>();
    announcementVM.clearForm();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return _AnnouncementDialog(
          title: 'Create Announcement',
          announcementVM: announcementVM,
          onSave: () async {
            final authViewModel = context.read<AuthViewModel>();
            final authorId = authViewModel.authenticatedUid;
            final profile = authViewModel.userData;
            if (authorId == null || authorId.trim().isEmpty || profile == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Your admin identity could not be verified. Please sign in again.'),
                ),
              );
              return;
            }

            final success = await announcementVM.saveAnnouncement(
              authorId: authorId,
              authorName: profile.fullName.trim().isEmpty
                  ? 'Administrator'
                  : profile.fullName.trim(),
            );
            if (success && dialogContext.mounted) {
              Navigator.of(dialogContext).pop();
            }
          },
        );
      },
    );
  }

  void _showAnnouncementDetails(BuildContext context, AnnouncementModel announcement) {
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
                announcement.isUrgent ? Icons.priority_high : Icons.campaign_outlined,
                color: announcement.isUrgent ? Colors.red : theme.primaryColor,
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
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getAudienceColor(announcement.audience).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'For: ${announcement.audience.toUpperCase()}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _getAudienceColor(announcement.audience),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      announcement.timeAgo,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  announcement.message,
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 16),
                Text(
                  'By ${announcement.authorName}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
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
      AnnouncementModel announcement,
      AnnouncementViewModel announcementVM,
      ) {
    switch (action) {
      case 'edit':
        _showEditAnnouncementDialog(context, announcement, announcementVM);
        break;
      case 'delete':
        _showDeleteConfirmation(context, announcement, announcementVM);
        break;
    }
  }

  void _showEditAnnouncementDialog(
      BuildContext context,
      AnnouncementModel announcement,
      AnnouncementViewModel announcementVM,
      ) {
    // Populate form with existing data
    announcementVM.titleController.text = announcement.title;
    announcementVM.messageController.text = announcement.message;
    announcementVM.updateAudienceSelection(announcement.audience);
    announcementVM.updateUrgentStatus(announcement.isUrgent);

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return _AnnouncementDialog(
          title: 'Edit Announcement',
          announcementVM: announcementVM,
          onSave: () async {
            final success = await announcementVM.updateAnnouncement(
              announcement.id,
              authorId: announcement.authorId,
              authorName: announcement.authorName,
            );
            if (success) {
              Navigator.of(dialogContext).pop();
            }
          },
        );
      },
    );
  }

  void _showDeleteConfirmation(
      BuildContext context,
      AnnouncementModel announcement,
      AnnouncementViewModel announcementVM,
      ) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Announcement'),
          content: Text('Are you sure you want to delete "${announcement.title}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await announcementVM.deleteAnnouncement(announcement.id);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }
}

// Reusable dialog for creating/editing announcements
class _AnnouncementDialog extends StatelessWidget {
  final String title;
  final AnnouncementViewModel announcementVM;
  final VoidCallback onSave;

  const _AnnouncementDialog({
    required this.title,
    required this.announcementVM,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Consumer<AnnouncementViewModel>(
      builder: (context, vm, child) {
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
              Text(title),
            ],
          ),
          content: SizedBox(
            width: MediaQuery.of(context).size.width * 0.8,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Audience Selection
                DropdownButtonFormField<String>(
                  value: vm.selectedAudience,
                  decoration: const InputDecoration(
                    labelText: 'Audience',
                    border: OutlineInputBorder(),
                  ),
                  items: vm.audienceOptions.map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: vm.updateAudienceSelection,
                ),
                const SizedBox(height: 16),

                // Urgent Checkbox
                Row(
                  children: [
                    Checkbox(
                      value: vm.isUrgent,
                      onChanged: (value) => vm.updateUrgentStatus(value ?? false),
                    ),
                    const Text('Mark as urgent'),
                  ],
                ),
                const SizedBox(height: 16),

                // Title Field
                TextField(
                  controller: vm.titleController,
                  onChanged: (_) => vm.notifyFormChanged(),
                  decoration: const InputDecoration(
                    labelText: 'Announcement Title',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                // Message Field
                TextField(
                  controller: vm.messageController,
                  onChanged: (_) => vm.notifyFormChanged(),
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Message',
                    border: OutlineInputBorder(),
                  ),
                ),

                // Error Display
                if (vm.error != null) ...[
                  const SizedBox(height: 16),
                  ErrorDisplay(
                    error: vm.error!,
                    onDismiss: () => vm.clearMessages(),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: vm.isSaving || !vm.isFormValid ? null : onSave,
              child: vm.isSaving
                  ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Text('Save'),
            ),
          ],
        );
      },
    );
  }
}