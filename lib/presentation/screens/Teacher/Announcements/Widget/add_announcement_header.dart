// lib/presentation/screens/Teacher/Announcements/Widget/add_announcement_header.dart
import 'package:flutter/material.dart';

class AddAnnouncementHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBackPressed;

  const AddAnnouncementHeader({
    super.key,
    required this.title,
    required this.onBackPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);

    return Container(
      padding: EdgeInsets.only(
        top: mediaQuery.padding.top,
        left: 16,
        right: 16,
        bottom: 16,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(
            color: theme.dividerColor,
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Close Button
            GestureDetector(
              onTap: onBackPressed,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: theme.dividerColor,
                    width: 0.5,
                  ),
                ),
                child: Icon(
                  Icons.close,
                  size: 20,
                  color: theme.textTheme.titleLarge?.color,
                ),
              ),
            ),

            const SizedBox(width: 16),

            // Title
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.titleLarge?.color,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            // Spacer to center the title
            const SizedBox(width: 56),
          ],
        ),
      ),
    );
  }
}