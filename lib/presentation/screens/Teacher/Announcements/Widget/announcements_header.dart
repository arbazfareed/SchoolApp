// lib/presentation/screens/Teacher/Announcements/Widget/announcements_header.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

class AnnouncementsHeader extends StatelessWidget {
  final VoidCallback onBackPressed;
  final bool isLoading;

  const AnnouncementsHeader({
    super.key,
    required this.onBackPressed,
    required this.isLoading,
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
        color: theme.scaffoldBackgroundColor.withOpacity(0.8),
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
            // Back Button
            if (isLoading)
              const ShimmerLoader(
                width: 40,
                height: 40,
                borderRadius: BorderRadius.all(Radius.circular(20)),
              )
            else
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
                    Icons.arrow_back_ios_new,
                    size: 18,
                    color: theme.textTheme.titleLarge?.color,
                  ),
                ),
              ),

            const SizedBox(width: 16),

            // Title
            Expanded(
              child: isLoading
                  ? const ShimmerLoader(
                width: 200,
                height: 24,
              )
                  : Text(
                'Events & Announcements',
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