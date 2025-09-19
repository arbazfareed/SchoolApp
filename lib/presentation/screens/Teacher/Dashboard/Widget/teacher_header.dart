// lib/presentation/widgets/Teacher/teacher_header.dart
import 'package:flutter/material.dart';
import 'package:school_system/presentation/widgets/common/shimmer_loader.dart';

class TeacherHeader extends StatelessWidget {
  final String userName;
  final String userAvatar;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onSettingsTap;
  final bool isLoading;

  const TeacherHeader({
    super.key,
    required this.userName,
    required this.userAvatar,
    this.onNotificationTap,
    this.onSettingsTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);

    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        mediaQuery.padding.top + 8,
        16,
        16,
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
      child: Row(
        children: [
          // User Avatar and Info
          Expanded(
            child: Row(
              children: [
                // Avatar
                if (isLoading)
                  const ShimmerLoader(
                    width: 40,
                    height: 40,
                    borderRadius: BorderRadius.all(Radius.circular(20)),
                  )
                else
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: theme.primaryColor.withOpacity(0.1),
                    child: Text(
                      _getInitials(userAvatar),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: theme.primaryColor,
                      ),
                    ),
                  ),
                const SizedBox(width: 12),

                // User Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isLoading)
                        const ShimmerLoader(width: 80, height: 12)
                      else
                        Text(
                          'Welcome back,',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                          ),
                        ),
                      const SizedBox(height: 2),
                      if (isLoading)
                        const ShimmerLoader(width: 120, height: 16)
                      else
                        Text(
                          userName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.textTheme.titleMedium?.color,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Notification Button
          if (isLoading)
            const ShimmerLoader(
              width: 40,
              height: 40,
              borderRadius: BorderRadius.all(Radius.circular(20)),
            )
          else
            Stack(
              children: [
                IconButton(
                  onPressed: onNotificationTap,
                  icon: Icon(
                    Icons.notifications_outlined,
                    color: theme.iconTheme.color,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: theme.primaryColor.withOpacity(0.1),
                    shape: const CircleBorder(),
                  ),
                ),
                // Notification Badge
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),

          const SizedBox(width: 8),

          // Settings Button (maintaining backward compatibility)
          if (isLoading)
            const ShimmerLoader(
              width: 40,
              height: 40,
              borderRadius: BorderRadius.all(Radius.circular(20)),
            )
          else
            IconButton(
              onPressed: onSettingsTap,
              icon: Icon(
                Icons.settings_outlined,
                color: theme.iconTheme.color,
              ),
              style: IconButton.styleFrom(
                backgroundColor: theme.primaryColor.withOpacity(0.1),
                shape: const CircleBorder(),
              ),
            ),
        ],
      ),
    );
  }

  String _getInitials(String name) {
    final words = name.trim().split(' ');
    if (words.length >= 2) {
      return '${words.first[0]}${words.last[0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : 'T';
  }
}