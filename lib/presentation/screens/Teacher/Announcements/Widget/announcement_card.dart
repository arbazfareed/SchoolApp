// lib/presentation/screens/Teacher/Announcements/Widget/announcement_card.dart
import 'package:flutter/material.dart';

class AnnouncementCard extends StatelessWidget {
  final Map<String, dynamic> announcement;
  final VoidCallback onTap;
  final VoidCallback onMoreTap;

  const AnnouncementCard({
    super.key,
    required this.announcement,
    required this.onTap,
    required this.onMoreTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      Text(
                        announcement['title'],
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.textTheme.titleMedium?.color,
                        ),
                      ),
                      const SizedBox(height: 4),

                      // Subject/Class
                      Text(
                        announcement['subject'],
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 16),

                // Date Column
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Date
                    Text(
                      _formatDate(announcement['date']),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                    ),

                    // Year or Time
                    if (announcement['time'] != null)
                      Text(
                        announcement['time'],
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                        ),
                      )
                    else
                      Text(
                        _extractYear(announcement['date']),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                        ),
                      ),
                  ],
                ),

                const SizedBox(width: 12),

                // More Options Button
                GestureDetector(
                  onTap: onMoreTap,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.more_vert,
                      color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5),
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(String dateString) {
    try {
      // Parse the date and format it for display
      final parts = dateString.split(' ');
      if (parts.length >= 2) {
        return '${parts[0]} ${parts[1].replaceAll(',', '')}';
      }
      return dateString;
    } catch (e) {
      return dateString;
    }
  }

  String _extractYear(String dateString) {
    try {
      // Extract year from date string
      final parts = dateString.split(' ');
      for (String part in parts) {
        if (part.contains('2024') || part.contains('2025')) {
          return part.replaceAll(',', '');
        }
      }
      return '';
    } catch (e) {
      return '';
    }
  }
}